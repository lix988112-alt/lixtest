/**
 * @author SGS Li xiang　新規　2026/11/16
 * サンプル依頼発行Service
 * 
 * サンプル依頼の共通処理。
 * LWCから呼び出される。
 */ 
public without sharing class SFA_AcrossSampleIssueService {

    // 製品名が設定Prefixで開始する場合、SWIR製品と判定する
    private static List<String> swirProductPrefixes;

    /**
     * CaseのSWIR製品判定結果を設定する。
     * 新規作成、製品変更、判定結果未設定または判定結果の直接変更時を対象とする。
     */
    public static void syncSwirProduct(List<Case> records, Map<Id, Case> oldMap) {
        if (records == null || records.isEmpty()) {
            return;
        }

        List<Case> targetCases = new List<Case>();
        Set<Id> productIds = new Set<Id>();
        for (Case c : records) {
            Case oldCase = oldMap == null ? null : oldMap.get(c.Id);
            if (oldCase != null && c.ACROSS_HIN_NAME__c == oldCase.ACROSS_HIN_NAME__c
                && String.isNotBlank(c.ACROSS_IsSWIRProduct__c)
                && c.ACROSS_IsSWIRProduct__c == oldCase.ACROSS_IsSWIRProduct__c) {
                continue;
            }
            targetCases.add(c);
            if (c.ACROSS_HIN_NAME__c != null) {
                productIds.add(c.ACROSS_HIN_NAME__c);
            }
        }
        if (targetCases.isEmpty()) {
            return;
        }

        // 製品マスタの名称を一括取得する。
        Map<Id, ProductMaster__c> productMap = new Map<Id, ProductMaster__c>();
        if (!productIds.isEmpty()) {
            productMap = new Map<Id, ProductMaster__c>([
                SELECT Id, Name FROM ProductMaster__c WHERE Id IN :productIds
            ]);
        }

        // SWIR製品の場合はYes、それ以外（製品未設定を含む）はNoを設定する。
        for (Case c : targetCases) {
            ProductMaster__c product = productMap.get(c.ACROSS_HIN_NAME__c);
            c.ACROSS_IsSWIRProduct__c = product != null && isSwirProduct(product.Name) ? 'Yes' : 'No';
        }
    }

    // SWIR製品判定
    public static Boolean isSwirProduct(String productName) {
        if (String.isBlank(productName)) {
            return false;
        }
        if (swirProductPrefixes == null) {
            swirProductPrefixes = new List<String>();
            for (SWIR_ProductSetting__mdt mdt : SWIR_ProductSetting__mdt.getAll().values()) {
                if (String.isNotBlank(mdt.ProductPrefix__c)) {
                    swirProductPrefixes.add(mdt.ProductPrefix__c);
                }
            }
        }
        for (String prefix : swirProductPrefixes) {
            if (productName.startsWith(prefix)) {
                return true;
            }
        }
        return false;
    }

    // To ccユーザのCaseレコード権限設定
    public static void syncShares(List<Case> records, Map<Id, Case> oldMap) {

        if (records == null || records.isEmpty()) {
            return;
        }

        Map<Id, Set<Id>> recipientsByCase = new Map<Id, Set<Id>>();
        Map<Id, Id> ownerByCase = new Map<Id, Id>();
        Set<Id> allRecipientIds = new Set<Id>();

        for (Case c : records) {
            if (oldMap != null && !needsRefresh(c, oldMap.get(c.Id))) {
                continue;
            }

            // 送信先を取得
            Set<Id> recipients = collectRecipientIds(c);
            if (!recipients.isEmpty()) {
                recipientsByCase.put(c.Id, recipients);
                ownerByCase.put(c.Id, c.OwnerId);
                allRecipientIds.addAll(recipients);
            }
        }
        if (recipientsByCase.isEmpty()) {
            return;
        }

        // 事業／営業が有効なユーザだけを共有対象とする
        Set<Id> eligibleUserIds = new Set<Id>();
        for (User u : [
            SELECT Id FROM User
            WHERE Id IN :allRecipientIds
            AND IsActive = true
            AND (ACROSS_BU_USER__c = true OR ACROSS_SALES_USER__c = true)
        ]) {
            eligibleUserIds.add(u.Id);
        }
        if (eligibleUserIds.isEmpty()) {
            return;
        }

        // 現存するManual共有を取得し、重複作成しない。
        Map<String, CaseShare> existing = new Map<String, CaseShare>();
        for (CaseShare s : [
            SELECT Id, CaseId, UserOrGroupId, CaseAccessLevel
            FROM CaseShare
            WHERE CaseId IN :recipientsByCase.keySet()
            AND UserOrGroupId IN :eligibleUserIds
            AND RowCause = 'Manual'
        ]) {
            existing.put(String.valueOf(s.CaseId) + ':' + String.valueOf(s.UserOrGroupId), s);
        }

        List<CaseShare> toInsert = new List<CaseShare>();
        List<CaseShare> toUpdate = new List<CaseShare>();
        for (Id caseId : recipientsByCase.keySet()) {
            for (Id userId : recipientsByCase.get(caseId)) {
                // 所有者は既に編集可能であり、所有者へのManual共有は作成しない。
                if (!eligibleUserIds.contains(userId) || userId == ownerByCase.get(caseId)) {
                    continue;
                }
                String key = String.valueOf(caseId) + ':' + String.valueOf(userId);
                CaseShare current = existing.get(key);
                if (current == null) {
                    toInsert.add(new CaseShare(
                        CaseId = caseId,
                        UserOrGroupId = userId,
                        CaseAccessLevel = 'Edit',
                        RowCause = Schema.CaseShare.RowCause.Manual
                    ));
                } else if (current.CaseAccessLevel == 'Read') {
                    current.CaseAccessLevel = 'Edit';
                    toUpdate.add(current);
                }
            }
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
        if (!toInsert.isEmpty()) {
            insert toInsert;
        }
    }

    /**
     * サンプル依頼Caseの回答・合意納期変更／キャンセル通知。
     * OppoMailTo__cが設定されているCaseのみ対象とする。
     * CANCELへの遷移を優先し、同時に納期が変更されてもキャンセル通知のみ送信する。
     */
    public static void notifySampleRequestChanged(List<Case> records, Map<Id, Case> oldMap) {
        if (records == null || records.isEmpty() || oldMap == null || oldMap.isEmpty()) {
            return;
        }

        List<Case> delvDateChangedCases = new List<Case>();
        List<Case> canceledCases = new List<Case>();
        for (Case currentCase : records) {
            Case previousCase = oldMap.get(currentCase.Id);
            if (previousCase == null || String.isBlank(currentCase.OppoMailTo__c)) {
                continue;
            }

            // CANCELへの状態遷移時は価格変更通知を重複送信しない。
            if (previousCase.Status != 'CANCEL' && currentCase.Status == 'CANCEL') {
                canceledCases.add(currentCase);
                continue;
            }
            // CANCEL状態では価格変更通知を送信しない。
            if (currentCase.Status == 'CANCEL') {
                continue;
            }
            if (currentCase.ACROSS_DELV_DATE__c != previousCase.ACROSS_DELV_DATE__c) {
                delvDateChangedCases.add(currentCase);
            }
        }

        sendNotification(delvDateChangedCases, 'AcrossSampleRequestFixPricInput', false);
        sendNotification(canceledCases, 'AcrossSampleRequestCancel', false);
    }

    /**
     * サンプル依頼通知メールの共通送信処理。
     * CaseのTo/Cc1～Cc7と発行者を宛先とし、指定時は操作ユーザも追加する。
     * 有効な宛先がないCaseはスキップし、送信結果の個別検証は行わない。
     */
    public static void sendNotification(List<Case> targetCases, String templateDeveloperName, Boolean includeCurrentUser) {
        if (targetCases == null || targetCases.isEmpty() || String.isBlank(templateDeveloperName)) {
            return;
        }

        Map<Integer, Set<Id>> recipientsByIndex = new Map<Integer, Set<Id>>();
        Set<Id> allRecipientIds = new Set<Id>();
        Integer index = 0;
        for (Case targetCase : targetCases) {
            Set<Id> recipients = collectRecipientIds(targetCase);
            if (includeCurrentUser == true) {
                recipients.add(UserInfo.getUserId());
            }
            if (!recipients.isEmpty()) {
                recipientsByIndex.put(index, recipients);
                allRecipientIds.addAll(recipients);
            }
            index++;
        }
        if (allRecipientIds.isEmpty()) {
            return;
        }

        Set<Id> activeUserIds = new Set<Id>();
        for (User userRecord : [SELECT Id FROM User WHERE Id IN :allRecipientIds]) {
            activeUserIds.add(userRecord.Id);
        }

        EmailTemplate et = [SELECT Id,Subject,Body FROM EmailTemplate WHERE DeveloperName = :templateDeveloperName LIMIT 1];
        List<OrgWideEmailAddress> senders = [
            SELECT Id FROM OrgWideEmailAddress
            WHERE Address = 'noreply-semicon-crm@sony.com' LIMIT 1
        ];

        List<Messaging.SingleEmailMessage> messages = new List<Messaging.SingleEmailMessage>();
        for (Integer i = 0; i < targetCases.size(); i++) {
            if (!recipientsByIndex.containsKey(i)) {
                continue;
            }
            Set<Id> validRecipients = new Set<Id>();
            for (Id userId : recipientsByIndex.get(i)) {
                if (activeUserIds.contains(userId)) {
                    validRecipients.add(userId);
                }
            }
            if (!validRecipients.isEmpty()) {
                messages.addAll(CRM_Utils.sendTemplateEmailViaUserId(
                    validRecipients, et.Id, senders[0].Id, 'Case', targetCases[i]
                ));
            }
        }
        if (!messages.isEmpty()) {
            Messaging.sendEmail(messages);
        }
    }

    /**
     * 共有対象ユーザの削除有無を判定する。
     * To、Cc1～Cc7およびサンプル依頼者の変更前後を比較する。
     */
    public static Boolean hasRemovedRecipients(Case nowCase, Case beforeCase) {
        if (nowCase == null || beforeCase == null) {
            return false;
        }
        Set<Id> oldRecipients = collectRecipientIds(beforeCase);
        // 変更後も共有対象となるユーザは除外する。
        oldRecipients.removeAll(collectRecipientIds(nowCase));
        return !oldRecipients.isEmpty();
    }

    // Case共有とメール通知で共通の送信先を取得する。
    // 操作ユーザの追加や権限・有効ユーザ判定は呼出元で行う。
    private static Set<Id> collectRecipientIds(Case c) {
        Set<Id> recipients = new Set<Id>();
        for (String value : new List<String>{
            c.OppoMailTo__c, c.OppoMailCc1__c, c.OppoMailCc2__c,
            c.OppoMailCc3__c, c.OppoMailCc4__c, c.OppoMailCc5__c,
            c.OppoMailCc6__c, c.OppoMailCc7__c,
            c.OppoMailToSampleCreater__c
        }) {
            Id userId = parseUserId(value);
            if (userId != null) {
                recipients.add(userId);
            }
        }
        return recipients;
    }

    // ユーザーID変換
    private static Id parseUserId(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            Id result = Id.valueOf(value.trim());
            return result.getSObjectType() == User.SObjectType ? result : null;
        } catch (Exception e) {
            // 過去データや誤入力されたIDは対象外とする。
            return null;
        }
    }

    // 権限設定判断
    private static Boolean needsRefresh(Case nowCase, Case beforeCase) {
        if (beforeCase == null) {
            return true;
        }
        // 事業部共有の再作成によりManual共有が削除される場合も再共有する。
        return nowCase.OwnerId != beforeCase.OwnerId
            || nowCase.ACROSS_JG_CTG__c != beforeCase.ACROSS_JG_CTG__c
            || (nowCase.Status != 'Draft' && beforeCase.Status == 'Draft') 
            || (nowCase.Status == 'Draft' && beforeCase.Status != 'Draft')
            // 削除フラグが解除された場合、共有権限を再設定する。
            || (beforeCase.DeleteFlg__c == true && nowCase.DeleteFlg__c == false)
            || nowCase.OppoMailTo__c != beforeCase.OppoMailTo__c
            || nowCase.OppoMailCc1__c != beforeCase.OppoMailCc1__c
            || nowCase.OppoMailCc2__c != beforeCase.OppoMailCc2__c
            || nowCase.OppoMailCc3__c != beforeCase.OppoMailCc3__c
            || nowCase.OppoMailCc4__c != beforeCase.OppoMailCc4__c
            || nowCase.OppoMailCc5__c != beforeCase.OppoMailCc5__c
            || nowCase.OppoMailCc6__c != beforeCase.OppoMailCc6__c
            || nowCase.OppoMailCc7__c != beforeCase.OppoMailCc7__c
            || nowCase.OppoMailToSampleCreater__c != beforeCase.OppoMailToSampleCreater__c;
    }
}
