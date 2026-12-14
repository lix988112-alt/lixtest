/** 商談なしサンプル依頼専用の添付資料管理。ファイル本体は標準アップロードで登録する。 */
public with sharing class SFA_AcrossSampleIssueNoOppService {
    public static final String TEMP_PREFIX = 'SFA_NOOPP_TMP_';
    public static final String TEMP_PATTERN = 'SFA_NOOPP_TMP_%';
    public static final String ISSUED_MARKER = 'SFA_NOOPP_ISSUED';
    public static final Integer RETENTION_HOURS = 24;

    // 画面単位の識別子をサーバで生成する（認可は別途ユーザIDで検証する）。
    public static String newSession() {
        return TEMP_PREFIX + EncodingUtil.convertToHex(Crypto.generateAesKey(128));
    }

    public static AuraHandledException invalidFile() {
        return new AuraHandledException(UserInfo.getLanguage().startsWith('ja')
            ? '添付資料が無効、変更済み、または有効期限切れです。添付資料を確認してください。'
            : 'An attachment is invalid, changed, or expired. Please check the attachments.');
    }

    private static Boolean isSession(String value) {
        return String.isNotBlank(value) && value.startsWith(TEMP_PREFIX)
            && value.length() == TEMP_PREFIX.length() + 32
            && Pattern.matches('[0-9a-fA-F]{32}', value.substring(TEMP_PREFIX.length()));
    }

    public static Boolean isManaged(ContentVersion version) {
        return version != null && ISSUED_MARKER.equals(version.SampleRequestFileUpload__c);
    }

    // 発行・取消・残留回収で同じDocumentをロックし、ロック取得後に最新状態を再取得する。
    private static Map<Id, ContentDocument> lockDocuments(Set<Id> documentIds) {
        return new Map<Id, ContentDocument>([
            SELECT Id, OwnerId, CreatedById, LatestPublishedVersionId
            FROM ContentDocument WHERE Id IN :documentIds FOR UPDATE
        ]);
    }

    // 所有者自身の自動関連以外の共有、公的リンク、複数バージョンがあるファイルは対象外とする。
    private static Map<Id, ContentVersion> getSafeTemporaryVersions(
        Map<Id, ContentDocument> documents, String sessionId, Id requiredUser, Boolean expiredOnly
    ) {
        Map<Id, ContentVersion> result = new Map<Id, ContentVersion>();
        if (documents.isEmpty()) return result;
        Set<Id> documentIds = documents.keySet();
        Datetime cutoff = System.now().addHours(-RETENTION_HOURS);
        Set<Id> versionIds = new Set<Id>();
        Map<Id, Id> documentByVersion = new Map<Id, Id>();
        for (ContentVersion v : [
            SELECT Id, ContentDocumentId, CreatedDate, CreatedById, VersionNumber,
                   SampleRequestFileUpload__c
            FROM ContentVersion WHERE ContentDocumentId IN :documentIds AND IsLatest = true
        ]) {
            ContentDocument doc = documents.get(v.ContentDocumentId);
            if (doc == null || doc.LatestPublishedVersionId != v.Id || (v.VersionNumber != '1' && v.VersionNumber != '1.0')
                || doc.OwnerId != doc.CreatedById || doc.OwnerId != v.CreatedById
                || (requiredUser != null && doc.OwnerId != requiredUser)
                || !isSession(v.SampleRequestFileUpload__c)
                || (sessionId != null && !sessionId.equals(v.SampleRequestFileUpload__c))
                || (expiredOnly && v.CreatedDate > cutoff)) continue;
            result.put(doc.Id, v);
            versionIds.add(v.Id);
            documentByVersion.put(v.Id, doc.Id);
        }
        if (result.isEmpty()) return result;
        // レコードや他ユーザ、グループ、ライブラリ等へ共有されたファイルは保持する。
        for (ContentDocumentLink link : [
            SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink
            WHERE ContentDocumentId IN :documentIds
        ]) {
            if (link.LinkedEntityId != documents.get(link.ContentDocumentId).OwnerId) {
                result.remove(link.ContentDocumentId);
            }
        }
        // 公開リンク（ContentDistribution）がある場合も削除・転用しない。
        if (!versionIds.isEmpty()) {
            for (ContentDistribution distribution : [
                SELECT ContentVersionId FROM ContentDistribution WHERE ContentVersionId IN :versionIds
            ]) {
                result.remove(documentByVersion.get(distribution.ContentVersionId));
            }
        }
        return result;
    }

    /** 本画面でアップロードした有効期限内の一時ファイルをCaseに関連付ける。 */
    public static void attach(Id caseId, String sessionId, List<Id> requestedIds) {
        if (requestedIds == null || requestedIds.isEmpty()) return;
        if (!isSession(sessionId)) throw invalidFile();
        Set<Id> ids = new Set<Id>(requestedIds);
        if (ids.contains(null)) throw invalidFile();
        Map<Id, ContentVersion> versions = getSafeTemporaryVersions(
            lockDocuments(ids), sessionId, UserInfo.getUserId(), false);
        if (versions.size() != ids.size()) throw invalidFile();
        Datetime cutoff = System.now().addHours(-RETENTION_HOURS);
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        List<ContentVersion> updates = new List<ContentVersion>();
        for (ContentVersion v : versions.values()) {
            if (v.CreatedDate <= cutoff) throw invalidFile();
            links.add(new ContentDocumentLink(ContentDocumentId = v.ContentDocumentId,
                LinkedEntityId = caseId, ShareType = 'V', Visibility = 'InternalUsers'));
            // 一時状態を解除し、再発行時に本機能の管理対象を識別できるようにする。
            updates.add(new ContentVersion(Id = v.Id, SampleRequestFileUpload__c = ISSUED_MARKER));
        }
        insert links;
        update updates;
    }

    /** 再発行時は本機能で登録したファイルのCase関連のみ削除する。 */
    public static void unlinkManaged(Id caseId, List<Id> requestedIds) {
        if (requestedIds == null || requestedIds.isEmpty()) return;
        Set<Id> ids = new Set<Id>(requestedIds);
        if (ids.contains(null)) throw invalidFile();
        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocumentId, ContentDocument.LatestPublishedVersion.SampleRequestFileUpload__c
            FROM ContentDocumentLink WHERE LinkedEntityId = :caseId AND ContentDocumentId IN :ids
        ];
        if (links.size() != ids.size()) throw invalidFile();
        for (ContentDocumentLink link : links) {
            if (!isManaged(link.ContentDocument.LatestPublishedVersion)) throw invalidFile();
        }
        // 他Caseや他機能への影響を避けるため、正式ファイル本体は削除しない。
        delete links;
    }

    /** 明示的な添付資料削除。任意のDocument IDによる削除を禁止する。 */
    public static void discard(String sessionId, Set<Id> ids) {
        if (!isSession(sessionId) || ids == null || ids.contains(null)) throw invalidFile();
        if (ids.isEmpty()) return;
        Map<Id, ContentDocument> docs = lockDocuments(ids);
        Map<Id, ContentVersion> versions = getSafeTemporaryVersions(docs, sessionId, UserInfo.getUserId(), false);
        // 期限切れ回収などで既に消えたファイルは画面から除去できるようにする。
        // 参照できないIDに対して削除は行わない。
        if (versions.size() != docs.size()) throw invalidFile();
        List<ContentDocument> targets = new List<ContentDocument>();
        for (Id documentId : versions.keySet()) targets.add(docs.get(documentId));
        if (!targets.isEmpty()) delete targets;
    }

    /** 取消時はイベント未受信のファイルを含め、現在ユーザ・本画面の安全な一時ファイルを回収する。 */
    public static void discardSession(String sessionId) {
        if (!isSession(sessionId)) throw invalidFile();
        Id userId = UserInfo.getUserId();
        Set<Id> ids = new Set<Id>();
        for (ContentVersion v : [
            SELECT ContentDocumentId FROM ContentVersion WHERE IsLatest = true
            AND CreatedById = :userId AND SampleRequestFileUpload__c = :sessionId
        ]) ids.add(v.ContentDocumentId);
        if (ids.isEmpty()) return;
        Map<Id, ContentDocument> docs = lockDocuments(ids);
        Map<Id, ContentVersion> versions = getSafeTemporaryVersions(docs, sessionId, userId, false);
        List<ContentDocument> targets = new List<ContentDocument>();
        for (Id documentId : versions.keySet()) targets.add(docs.get(documentId));
        if (!targets.isEmpty()) delete targets;
    }

    /** ログインユーザ自身の期限切れ一時ファイルを画面初期表示時に回収する。 */
    public static void purgeMyExpired() {
        Id userId = UserInfo.getUserId();
        Datetime cutoff = System.now().addHours(-RETENTION_HOURS);
        String marker = TEMP_PATTERN;
        Set<Id> ids = new Set<Id>();
        for (ContentVersion v : [
            SELECT ContentDocumentId FROM ContentVersion
            WHERE IsLatest = true AND CreatedById = :userId
            AND SampleRequestFileUpload__c LIKE :marker AND CreatedDate <= :cutoff
            ORDER BY CreatedDate ASC LIMIT 100
        ]) ids.add(v.ContentDocumentId);
        if (ids.isEmpty()) return;
        Map<Id, ContentDocument> docs = lockDocuments(ids);
        Map<Id, ContentVersion> versions = getSafeTemporaryVersions(docs, null, userId, true);
        List<ContentDocument> targets = new List<ContentDocument>();
        for (Id documentId : versions.keySet()) targets.add(docs.get(documentId));
        if (!targets.isEmpty()) {
            for (Database.DeleteResult result : Database.delete(targets, false)) {
                if (!result.isSuccess()) {
                    System.debug(LoggingLevel.WARN, '一時ファイル回収失敗: ' + result.getErrors());
                }
            }
        }
    }
}
