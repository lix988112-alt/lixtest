/**
 * 商談なしサンプル依頼発行。
 * 商談・商談商品を使用せず、SampleRequest__cとCaseを新規発行／再発行する。
 * 商談あり正式版を参考に、必要な処理を本クラス内で実装する。
 */
public with sharing class SFA_AcrossSampleIssueNoOppController {

    private static final String ISSUED_STATUS = '発行済';
    private static final String RETURN_STATUS = '差戻し';
    private static final String SONY_HK_SETTING_NAME = 'Sony_HK';
    private static final String SSS_SH_FINAL_CUSTOMER_NAME = 'Sony Semiconductor Solutions (Shanghai) Limited';

    // POCで定義された販売会社6件を対象とする。
    private static final Set<String> SALES_COMPANY_SETTING_NAMES = new Set<String>{
        'ADMS', 'ADMT', 'SSS_A', 'SSS_E', 'SSS_K', 'Sony_HK'
    };

    // 商談ありCaseやSFA発行以外のCaseを誤って更新しないための条件。
    // SFA発行の識別には既存通知処理と同じTo項目を使用する。
    private static final String CASE_SCOPE =
        ' AND RecordType.DeveloperName = \'Sample_Request\'' +
        ' AND Opportunity__c = null AND OpportunityLineItem__c = null AND OppoMailTo__c != null';

    public class InitResponse {
        @AuraEnabled public String uploadSessionId;
        @AuraEnabled public List<SalesCompanyOption> salesCompanies;
        @AuraEnabled public List<String> currencyOptions;
        @AuraEnabled public List<PicklistOption> sampleStatusOptions;
    }

    public class SalesCompanyOption {
        @AuraEnabled public Id accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public String currencyIsoCode;
    }

    public class SaveRequest {
        @AuraEnabled public String uploadSessionId;
        @AuraEnabled public List<Id> temporaryDocumentIds;
        @AuraEnabled public List<Id> removedDocumentIds;
        @AuraEnabled public Id sampleRequestId;
        @AuraEnabled public Id targetCaseId;
        @AuraEnabled public Id accountId;
        @AuraEnabled public Id productMasterId;
        @AuraEnabled public Decimal requestPrice;
        @AuraEnabled public String sampleStatus;
        @AuraEnabled public Decimal requestQty;
        @AuraEnabled public Date requestDelvDate;
        @AuraEnabled public String currencyIsoCode;
        @AuraEnabled public String remarks;
        @AuraEnabled public String toUserId;
        @AuraEnabled public String cc1UserId;
        @AuraEnabled public String cc2UserId;
        @AuraEnabled public String cc3UserId;
        @AuraEnabled public String cc4UserId;
        @AuraEnabled public String cc5UserId;
        @AuraEnabled public String cc6UserId;
        @AuraEnabled public String cc7UserId;
    }

    public class SaveResponse {
        @AuraEnabled public String uploadSessionId;
        @AuraEnabled public Id sampleRequestId;
        @AuraEnabled public String sampleRequestName;
        @AuraEnabled public Id caseId;
        @AuraEnabled public String message;
    }

    public class CaseDetail {
        @AuraEnabled public Id sampleRequestId;
        @AuraEnabled public String sampleRequestName;
        @AuraEnabled public Id caseId;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public String status;
        @AuraEnabled public String issueStatus;
        @AuraEnabled public String returnReason;
        @AuraEnabled public Boolean canResubmit;
        @AuraEnabled public Id accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public Id productMasterId;
        @AuraEnabled public String productMasterName;
        @AuraEnabled public String productMasterCode;
        @AuraEnabled public Decimal requestPrice;
        @AuraEnabled public String sampleStatus;
        @AuraEnabled public Decimal requestQty;
        @AuraEnabled public Date requestDelvDate;
        @AuraEnabled public String currencyIsoCode;
        @AuraEnabled public String remarks;
        @AuraEnabled public String toUserId;
        @AuraEnabled public String toUserName;
        @AuraEnabled public String cc1UserId;
        @AuraEnabled public String cc1UserName;
        @AuraEnabled public String cc2UserId;
        @AuraEnabled public String cc2UserName;
        @AuraEnabled public String cc3UserId;
        @AuraEnabled public String cc3UserName;
        @AuraEnabled public String cc4UserId;
        @AuraEnabled public String cc4UserName;
        @AuraEnabled public String cc5UserId;
        @AuraEnabled public String cc5UserName;
        @AuraEnabled public String cc6UserId;
        @AuraEnabled public String cc6UserName;
        @AuraEnabled public String cc7UserId;
        @AuraEnabled public String cc7UserName;
        @AuraEnabled public List<FileRow> uploadedFiles;
    }

    // 添付資料の表示情報。商談なし専用の管理ファイルのみ削除可能とする。
    public class FileRow {
        @AuraEnabled public Boolean removable;
        @AuraEnabled public Id documentId;
        @AuraEnabled public String name;
    }

    @AuraEnabled
    public static void deleteTemporaryFile(String uploadSessionId, Id documentId) {
        if (documentId == null) throw SFA_AcrossSampleIssueNoOppService.invalidFile();
        SFA_AcrossSampleIssueNoOppService.discard(uploadSessionId, new Set<Id>{documentId});
    }

    @AuraEnabled
    public static void cancelTemporaryFiles(String uploadSessionId) {
        SFA_AcrossSampleIssueNoOppService.discardSession(uploadSessionId);
    }

    private class SalesCompany {
        public AccountNmSetting__mdt setting;
        public Account account;
    }

    // ============================================================================
    // 初期表示・製品／販売会社／送信先
    // ============================================================================

    @AuraEnabled
    public static InitResponse initData() {
        // 残留回収の失敗で画面初期表示を妨げない。
        try {
            SFA_AcrossSampleIssueNoOppService.purgeMyExpired();
        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, '一時ファイル回収失敗: ' + e.getMessage());
        }
        InitResponse response = new InitResponse();
        response.uploadSessionId = SFA_AcrossSampleIssueNoOppService.newSession();
        response.currencyOptions = getActivePicklistValues(Case.ACROSS_CURR__c);
        response.sampleStatusOptions = getActivePicklistOptions(
            Case.ACROSS_SMPL_ST__c, getAllowedSampleStatuses());
        response.salesCompanies = new List<SalesCompanyOption>();
        for (SalesCompany company : getAllowedSalesCompanies().values()) {
            SalesCompanyOption option = new SalesCompanyOption();
            option.accountId = company.account.Id;
            option.accountName = company.account.Name;
            // 商談の通貨がないためPOCのUSDを基本とし、正式版と同じSSS Eの例外を適用する。
            option.currencyIsoCode = company.setting.AccountAbbreviation__c == '06'
                || company.setting.DeveloperName == 'SSS_E' ? 'EUR' : 'USD';
            response.salesCompanies.add(option);
        }
        return response;
    }

    // 販社設定のAccountIdを優先し、取得できない場合はAccountNameで検索する。
    // 同名Accountは正式版と同じCreatedDate DESC、Id DESCの先頭を採用する。
    private static Map<Id, SalesCompany> getAllowedSalesCompanies() {
        List<AccountNmSetting__mdt> settings = [
            SELECT DeveloperName, AccountAbbreviation__c, AccountId__c, AccountName__c,
                   AcrossCustId__c, AcrossCustFullName__c, AcrossCustName__c
            FROM AccountNmSetting__mdt
            WHERE DeveloperName IN :SALES_COMPANY_SETTING_NAMES
            ORDER BY DeveloperName ASC
        ];
        Map<String, Id> configuredIdByName = new Map<String, Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<String> accountNames = new Set<String>();
        for (AccountNmSetting__mdt setting : settings) {
            if (String.isNotBlank(setting.AccountId__c)) {
                try {
                    Id configuredId = (Id) setting.AccountId__c.trim();
                    if (configuredId.getSObjectType() == Account.SObjectType) {
                        configuredIdByName.put(setting.DeveloperName, configuredId);
                        accountIds.add(configuredId);
                    }
                } catch (Exception e) {
                    System.debug(LoggingLevel.WARN, 'The AccountId format for the account name setting is invalid: ' + setting.DeveloperName + ' / ' + e.getMessage());
                }
            }
            if (String.isNotBlank(setting.AccountName__c)) {
                accountNames.add(setting.AccountName__c.trim());
            }
        }

        Map<Id, Account> accountById = new Map<Id, Account>();
        Map<String, Account> accountByName = new Map<String, Account>();
        if (!accountIds.isEmpty() || !accountNames.isEmpty()) {
            for (Account acc : [
                SELECT Id, Name, EXACTSID__c, EXACTSID__r.Name, EXACTSID__r.OPEN_FLG__c, EXACTSID__r.EXA_RES_ORG__c
                FROM Account
                WHERE Id IN :accountIds OR Name IN :accountNames
                ORDER BY CreatedDate DESC, Id DESC
            ]) {
                accountById.put(acc.Id, acc);
                if (!accountByName.containsKey(acc.Name)) {
                    accountByName.put(acc.Name, acc);
                }
            }
        }

        Map<Id, SalesCompany> result = new Map<Id, SalesCompany>();
        for (AccountNmSetting__mdt setting : settings) {
            Account acc = accountById.get(configuredIdByName.get(setting.DeveloperName));
            if (acc == null && String.isNotBlank(setting.AccountName__c)) {
                acc = accountByName.get(setting.AccountName__c.trim());
            }
            if (acc != null && !result.containsKey(acc.Id)) {
                SalesCompany company = new SalesCompany();
                company.setting = setting;
                company.account = acc;
                result.put(acc.Id, company);
            }
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static ProductMasterInfo getProductMasterInfo(Id productMasterId) {
        if (productMasterId == null) {
            return null;
        }
        // 商談なしの候補条件に合致し、参照可能な製品であることを確認する。
        ProductMaster__c pm = getEligibleProductMaster(productMasterId);
        ProductMasterInfo info = new ProductMasterInfo();
        info.productMasterId = pm.Id;
        info.productMasterName = pm.Name;
        info.productMasterCode = pm.ACROSS_HIN_CD__c;
        info.isSwir = SFA_AcrossSampleIssueService.isSwirProduct(pm.Name);
        return info;
    }

    @AuraEnabled(cacheable=true)
    public static String getUserName(Id userId) {
        if (userId == null) {
            return null;
        }
        User targetUser = [SELECT Name FROM User WHERE Id = :userId LIMIT 1];
        return targetUser.Name;
    }

    // 商談なし専用の製品検索条件。暫定条件のため、確定後にLWC側と併せて変更する。
    private static ProductMaster__c getEligibleProductMaster(Id productMasterId) {
        if (productMasterId == null) {
            throw new AuraHandledException('製品を選択してください。');
        }
        List<ProductMaster__c> products = [
            SELECT Id, Name, ACROSS_HIN_CD__c
            FROM ProductMaster__c
            WHERE Id = :productMasterId AND ACROSS_ESCS_KBN__c = 'S'
            AND ConsolidatedCategory__c IN ('DUKMHB', 'PAIAAZ')
            LIMIT 1
        ];
        if (products.isEmpty()) {
            throw new AuraHandledException('選択された製品は指定できません。');
        }
        return products[0];
    }

    // ============================================================================
    // 新規発行・再発行
    // ============================================================================

    @AuraEnabled
    public static SaveResponse save(String requestJson) {
        SaveRequest req = parseRequest(requestJson);
        if (req.targetCaseId != null || req.sampleRequestId != null) {
            throw new AuraHandledException('サンプル依頼の入力情報が正しくありません。');
        }
        validateRequest(req);
        if (req.removedDocumentIds != null && !req.removedDocumentIds.isEmpty()) {
            throw SFA_AcrossSampleIssueNoOppService.invalidFile();
        }
        SalesCompany company = getSelectedSalesCompany(req.accountId);
        Id productId = getEligibleProductMaster(req.productMasterId).Id;

        Schema.RecordTypeInfo sampleRequestRtInfo = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Sample_Request');
        if (sampleRequestRtInfo == null) {
            throw new AuraHandledException('サンプル依頼のレコードタイプが見つかりません。');
        }

        Case c = new Case();
        c.RecordTypeId = sampleRequestRtInfo.getRecordTypeId();
        c.Status = 'Draft';
        c.AcrSendStatus__c = ISSUED_STATUS;
        // 商談・商談商品は使用しない。
        applyCompanyFields(c, company);
        c.ACROSS_HIN_NAME__c = productId;
        applyRequestFields(c, req);

        Savepoint sp = Database.setSavepoint();
        try {
            SampleRequest__c sampleRequest = new SampleRequest__c(
                Account__c = company.account.Id,
                ProductMaster__c = productId,
                Status__c = ISSUED_STATUS,
                ReturnReason__c = null
            );
            insert sampleRequest;
            insert c;
            SFA_AcrossSampleIssueNoOppService.attach(c.Id, req.uploadSessionId, req.temporaryDocumentIds);
            // SFA側のサンプル依頼とACROSS側のCaseを関連付ける。
            sampleRequest.Case__c = c.Id;
            update sampleRequest;
            // 既存のCaseTriggerによる共有処理、および正式版と同じ発行通知を利用する。
            SFA_AcrossSampleIssueService.sendNotification(new List<Case>{c}, 'AcrossSampleRequestIssued', true);
            sampleRequest = [SELECT Id, Name FROM SampleRequest__c WHERE Id = :sampleRequest.Id];
            return buildSaveResponse(sampleRequest, c.Id, System.Label.SFA_ACR_MSG_SampleRequestSubmitted);
        } catch (DmlException e) {
            Database.rollback(sp);
            throw new AuraHandledException(e.getNumDml() > 0 ? e.getDmlMessage(0) : e.getMessage());
        } catch (Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }

    @AuraEnabled
    public static SaveResponse resubmitReturnedCase(String requestJson) {
        SaveRequest req = parseRequest(requestJson);
        if (req.sampleRequestId == null || req.targetCaseId == null) {
            throw new AuraHandledException('対象の商談なしサンプル依頼Caseが見つからないか、参照できません。');
        }
        // 正式版と同じ再発行資格を本クラス内で判定する。
        if (!canReissueSampleRequest()) {
            throw new AuraHandledException('対象のCaseは再発行できない状態、または再発行権限がありません。');
        }
        validateRequest(req);
        SalesCompany company = getSelectedSalesCompany(req.accountId);
        Id productId = getEligibleProductMaster(req.productMasterId).Id;

        // 保存時に対象Caseをロックし、商談なし・差戻し・非CANCELを再確認する。
        Id caseId = req.targetCaseId;
        String query = 'SELECT Id, CaseNumber, Status, AcrSendStatus__c, ACROSS_FinalAccount__c, '
            + 'ACROSS_SalesAccount__c, ACROSS_RouteAccount__c, ACROSS_RouteCustomerAddress__c '
            + 'FROM Case WHERE Id = :caseId' + CASE_SCOPE + ' LIMIT 1 FOR UPDATE';
        List<Case> records = Database.query(query);
        if (records.isEmpty()) {
            throw new AuraHandledException('対象の商談なしサンプル依頼Caseが見つからないか、参照できません。');
        }
        Case c = records[0];
        if (c.AcrSendStatus__c != RETURN_STATUS || c.Status == 'CANCEL' || !hasRecordEditAccess(caseId)) {
            throw new AuraHandledException('対象のCaseは再発行できない状態、または再発行権限がありません。');
        }

        // Case→サンプル依頼の順序でロックし、差戻し同期処理とロック順を統一する。
        Id sampleRequestId = req.sampleRequestId;
        List<SampleRequest__c> headers = [
            SELECT Id, Name, Case__c, Status__c, ReturnReason__c
            FROM SampleRequest__c WHERE Id = :sampleRequestId AND Case__c = :caseId
            LIMIT 1 FOR UPDATE
        ];
        if (headers.isEmpty() || headers[0].Status__c != RETURN_STATUS
            || !hasRecordEditAccess(sampleRequestId)) {
            throw new AuraHandledException('対象のサンプル依頼は再発行できない状態、または再発行権限がありません。');
        }
        SampleRequest__c sampleRequest = headers[0];
        applyCompanyFields(c, company);
        c.ACROSS_HIN_NAME__c = productId;
        applyRequestFields(c, req);
        c.AcrSendStatus__c = ISSUED_STATUS;
        // 正式版と同様、再発行時は元Caseを更新する。本社コメントの消去は行わない。
        Savepoint sp = Database.setSavepoint();
        try {
            // 添付資料を確定してからCaseの発行状態を更新する。
            SFA_AcrossSampleIssueNoOppService.unlinkManaged(caseId, req.removedDocumentIds);
            SFA_AcrossSampleIssueNoOppService.attach(caseId, req.uploadSessionId, req.temporaryDocumentIds);
            update c;
            sampleRequest.Account__c = company.account.Id;
            sampleRequest.ProductMaster__c = productId;
            sampleRequest.Status__c = ISSUED_STATUS;
            sampleRequest.ReturnReason__c = null;
            update sampleRequest;
            SFA_AcrossSampleIssueService.sendNotification(new List<Case>{c}, 'AcrossSampleRequestIssued', true);
            return buildSaveResponse(sampleRequest, c.Id, System.Label.SFA_ACR_MSG_SampleRequestResubmitted);
        } catch (DmlException e) {
            Database.rollback(sp);
            throw new AuraHandledException(e.getNumDml() > 0 ? e.getDmlMessage(0) : e.getMessage());
        } catch (Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }

    private static SaveResponse buildSaveResponse(SampleRequest__c sampleRequest, Id caseId, String message) {
        SaveResponse response = new SaveResponse();
        response.uploadSessionId = SFA_AcrossSampleIssueNoOppService.newSession();
        response.sampleRequestId = sampleRequest.Id;
        response.sampleRequestName = sampleRequest.Name;
        response.caseId = caseId;
        response.message = message;
        return response;
    }

    private static SaveRequest parseRequest(String requestJson) {
        if (String.isBlank(requestJson)) {
            throw new AuraHandledException('サンプル依頼の入力情報が正しくありません。');
        }
        SaveRequest req;
        try {
            req = (SaveRequest) JSON.deserialize(requestJson, SaveRequest.class);
        } catch (Exception e) {
            throw new AuraHandledException('サンプル依頼の入力情報が正しくありません。');
        }
        if (req == null) {
            throw new AuraHandledException('サンプル依頼の入力情報が正しくありません。');
        }
        return req;
    }

    // 商談なし専用の保存時検証。正式版Controllerのチェックは変更しない。
    // 数値の上限・桁数は提供された正式版LWCに合わせる。
    private static void validateRequest(SaveRequest req) {
        if (req.accountId == null) {
            throw new AuraHandledException('販売会社名称を選択してください。');
        }
        if (req.productMasterId == null) {
            throw new AuraHandledException('製品を選択してください。');
        }
        if (String.isBlank(req.toUserId)) {
            throw new AuraHandledException('送信先（To）を選択してください。');
        }
        if (req.requestPrice != null && (req.requestPrice < 0 || req.requestPrice > 9999999.99
            || req.requestPrice != req.requestPrice.setScale(2))) {
            throw new AuraHandledException('希望仕切価格は0～9999999.99の範囲で、小数点以下2桁以内で入力してください。');
        }
        if (req.requestQty != null && (req.requestQty < 0 || req.requestQty > 9999999
            || req.requestQty != req.requestQty.setScale(0))) {
            throw new AuraHandledException('サンプル希望数量は0～9999999の整数で入力してください。');
        }
        if (String.isNotBlank(req.sampleStatus) && !getActivePicklistValues(
            Case.ACROSS_SMPL_ST__c, getAllowedSampleStatuses()).contains(req.sampleStatus)) {
            throw new AuraHandledException('選択されたサンプルステータスは指定できません。');
        }
        if (String.isNotBlank(req.currencyIsoCode) && !getActivePicklistValues(
            Case.ACROSS_CURR__c).contains(req.currencyIsoCode)) {
            throw new AuraHandledException('選択された通貨は指定できません。');
        }
        // 商談なしのみ、User IDの形式・存在および正式版LWCと同じ宛先候補条件を保存時にも検証する。
        Set<Id> recipientIds = new Set<Id>();
        for (String textId : new List<String>{req.toUserId, req.cc1UserId, req.cc2UserId, req.cc3UserId,
                req.cc4UserId, req.cc5UserId, req.cc6UserId, req.cc7UserId}) {
            if (String.isBlank(textId)) {
                continue;
            }
            try {
                Id userId = Id.valueOf(textId.trim());
                if (userId.getSObjectType() != User.SObjectType) {
                    throw new AuraHandledException('指定されたメール送信先に無効なユーザが含まれています。送信先を選択し直してください。');
                }
                recipientIds.add(userId);
            } catch (Exception e) {
                throw new AuraHandledException('指定されたメール送信先に無効なユーザが含まれています。送信先を選択し直してください。');
            }
        }
        Set<Id> eligibleRecipientIds = new Set<Id>();
        for (User recipient : [
            SELECT Id, IsActive, BatchExecuteFlg__c, UserType__c, IsCommunityUser__c
            FROM User WHERE Id IN :recipientIds
        ]) {
            if ((recipient.IsActive || (!recipient.IsActive && recipient.BatchExecuteFlg__c == true))
                && recipient.UserType__c != '社外ユーザ' && recipient.UserType__c != 'External User'
                && recipient.IsCommunityUser__c == false) {
                eligibleRecipientIds.add(recipient.Id);
            }
        }
        if (eligibleRecipientIds.size() != recipientIds.size()) {
            throw new AuraHandledException('指定されたメール送信先に無効なユーザが含まれています。送信先を選択し直してください。');
        }
    }

    private static SalesCompany getSelectedSalesCompany(Id accountId) {
        SalesCompany company = getAllowedSalesCompanies().get(accountId);
        if (company == null) {
            throw new AuraHandledException('選択された販売会社は指定できません。');
        }
        return company;
    }

    // POCの商談なし固有の顧客割当を維持する。
    // 通常は販売会社を販売先・最終顧客に設定し、Sony HKの場合だけ上海法人を最終顧客に設定する。
    // EXACTSの採用可否と顧客略称の解決は正式版を参考に本クラス内で実装する。
    private static void applyCompanyFields(Case c, SalesCompany company) {
        Account salesAcc = company.account;
        Account finalAcc = salesAcc;
        if (company.setting.DeveloperName == SONY_HK_SETTING_NAME) {
            List<Account> shanghaiAccounts = [
                SELECT Id, Name, EXACTSID__c, EXACTSID__r.Name, EXACTSID__r.OPEN_FLG__c, EXACTSID__r.EXA_RES_ORG__c
                FROM Account WHERE Name = :SSS_SH_FINAL_CUSTOMER_NAME LIMIT 2
            ];
            if (shanghaiAccounts.size() != 1) {
                throw new AuraHandledException('上海法人に対応する最終顧客の取引先を特定できません。販売会社の設定を確認してください。');
            }
            finalAcc = shanghaiAccounts[0];
        }

        // 販社変更時に旧顧客の住所を引き継がない。変更のない顧客の既存住所は保持する。
        if (c.ACROSS_SalesAccount__c != salesAcc.Id) {
            c.ACROSS_SalesCustomerAddress__c = null;
        }
        if (c.ACROSS_FinalAccount__c != finalAcc.Id) {
            c.ACROSS_FinalCustomerAddress__c = null;
        }
        c.ACROSS_SalesAccount__c = salesAcc.Id;
        c.ACROSS_SALES_EXACTSID__c = hasPublicExacts(salesAcc) ? salesAcc.EXACTSID__c : null;
        c.ACROSS_FinalAccount__c = finalAcc.Id;
        c.ACROSS_FINAL_EXACTSID__c = hasPublicExacts(finalAcc) ? finalAcc.EXACTSID__c : null;
        c.ACROSS_CUST_NM__c = getAcrossCustId(company.setting);
        // 商談なしでは経由顧客は設定しない。
        c.ACROSS_RouteAccount__c = null;
        c.ACROSS_ROTE_EXACTSID__c = null;
        c.ACROSS_RouteCustomerAddress__c = null;
    }

    private static void applyRequestFields(Case c, SaveRequest req) {
        applyRequestValues(c, req.requestPrice, req.sampleStatus, req.requestQty,
            req.requestDelvDate, req.currencyIsoCode, req.remarks);
        applyRecipients(c, req.toUserId, req.cc1UserId, req.cc2UserId,
            req.cc3UserId, req.cc4UserId, req.cc5UserId, req.cc6UserId, req.cc7UserId);
    }

    // 商談を介したアクセス制御がないため、商談なしの再発行では対象Caseの編集権限も確認する。
    private static Boolean hasRecordEditAccess(Id recordId) {
        List<UserRecordAccess> accesses = [
            SELECT RecordId, HasEditAccess FROM UserRecordAccess
            WHERE UserId = :UserInfo.getUserId() AND RecordId = :recordId
        ];
        return !accesses.isEmpty() && accesses[0].HasEditAccess;
    }

    // ============================================================================
    // 参照・再発行初期表示
    // ============================================================================

    @AuraEnabled
    public static CaseDetail getCaseDetail(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('対象のサンプル依頼が見つからないか、参照できません。');
        }
        // サンプル依頼画面からはヘッダID、既存メールURLからはCase IDを受け付ける。
        List<SampleRequest__c> headers = new List<SampleRequest__c>();
        if (recordId.getSObjectType() == SampleRequest__c.SObjectType) {
            headers = [SELECT Id, Name, Account__c, Account__r.Name, ProductMaster__c,
                ProductMaster__r.Name, ProductMaster__r.ACROSS_HIN_CD__c, Case__c, Status__c, ReturnReason__c
                FROM SampleRequest__c WHERE Id = :recordId LIMIT 1];
        } else if (recordId.getSObjectType() == Case.SObjectType) {
            headers = [SELECT Id, Name, Account__c, Account__r.Name, ProductMaster__c,
                ProductMaster__r.Name, ProductMaster__r.ACROSS_HIN_CD__c, Case__c, Status__c, ReturnReason__c
                FROM SampleRequest__c WHERE Case__c = :recordId LIMIT 2];
        }
        if (headers.size() != 1 || headers[0].Case__c == null) {
            throw new AuraHandledException('対象のサンプル依頼を特定できないか、参照できません。');
        }
        SampleRequest__c sampleRequest = headers[0];
        Id caseId = sampleRequest.Case__c;
        String query = 'SELECT Id, CaseNumber, Status, AcrSendStatus__c, AcrReturnReason__c, '
            + 'ACROSS_SalesAccount__c, ACROSS_SalesAccount__r.Name, ACROSS_HIN_NAME__c, '
            + 'ACROSS_HIN_NAME__r.Name, ACROSS_HIN_NAME__r.ACROSS_HIN_CD__c, ACROSS_REQ_PRICE__c, '
            + 'ACROSS_SMPL_ST__c, ACROSS_REQ_QTY__c, ACROSS_REQ_DELV_DATE__c, ACROSS_CURR__c, ACROSS_REM__c, '
            + 'OppoMailTo__c, OppoMailCc1__c, OppoMailCc2__c, OppoMailCc3__c, OppoMailCc4__c, '
            + 'OppoMailCc5__c, OppoMailCc6__c, OppoMailCc7__c FROM Case WHERE Id = :caseId' + CASE_SCOPE
            + ' AND (AcrSendStatus__c IN (\'発行済\', \'差戻し\') OR Status = \'CANCEL\') LIMIT 1';
        List<Case> records = Database.query(query);
        if (records.isEmpty()) {
            throw new AuraHandledException('対象の商談なしサンプル依頼Caseが見つからないか、参照できません。');
        }

        Case c = records[0];
        CaseDetail detail = new CaseDetail();
        detail.sampleRequestId = sampleRequest.Id;
        detail.sampleRequestName = sampleRequest.Name;
        detail.caseId = c.Id;
        detail.caseNumber = c.CaseNumber;
        detail.status = c.Status;
        detail.issueStatus = c.AcrSendStatus__c;
        detail.returnReason = String.isNotBlank(c.AcrReturnReason__c)
            ? c.AcrReturnReason__c : sampleRequest.ReturnReason__c;
        detail.canResubmit = sampleRequest.Status__c == RETURN_STATUS
            && c.AcrSendStatus__c == RETURN_STATUS && c.Status != 'CANCEL'
            && canReissueSampleRequest() && hasRecordEditAccess(c.Id)
            && hasRecordEditAccess(sampleRequest.Id);
        detail.accountId = sampleRequest.Account__c;
        detail.accountName = sampleRequest.Account__r == null ? null : sampleRequest.Account__r.Name;
        detail.productMasterId = sampleRequest.ProductMaster__c;
        detail.productMasterName = sampleRequest.ProductMaster__r == null ? null : sampleRequest.ProductMaster__r.Name;
        detail.productMasterCode = sampleRequest.ProductMaster__r == null ? null : sampleRequest.ProductMaster__r.ACROSS_HIN_CD__c;
        detail.requestPrice = c.ACROSS_REQ_PRICE__c;
        detail.sampleStatus = c.ACROSS_SMPL_ST__c;
        detail.requestQty = c.ACROSS_REQ_QTY__c;
        detail.requestDelvDate = c.ACROSS_REQ_DELV_DATE__c;
        detail.currencyIsoCode = c.ACROSS_CURR__c;
        detail.remarks = c.ACROSS_REM__c;
        detail.toUserId = c.OppoMailTo__c;
        detail.cc1UserId = c.OppoMailCc1__c;
        detail.cc2UserId = c.OppoMailCc2__c;
        detail.cc3UserId = c.OppoMailCc3__c;
        detail.cc4UserId = c.OppoMailCc4__c;
        detail.cc5UserId = c.OppoMailCc5__c;
        detail.cc6UserId = c.OppoMailCc6__c;
        detail.cc7UserId = c.OppoMailCc7__c;

        Map<String, String> userNames = getUserNamesByTextIds(new List<String>{
            detail.toUserId, detail.cc1UserId, detail.cc2UserId, detail.cc3UserId,
            detail.cc4UserId, detail.cc5UserId, detail.cc6UserId, detail.cc7UserId
        });
        detail.toUserName = userNames.get(detail.toUserId);
        detail.cc1UserName = userNames.get(detail.cc1UserId);
        detail.cc2UserName = userNames.get(detail.cc2UserId);
        detail.cc3UserName = userNames.get(detail.cc3UserId);
        detail.cc4UserName = userNames.get(detail.cc4UserId);
        detail.cc5UserName = userNames.get(detail.cc5UserId);
        detail.cc6UserName = userNames.get(detail.cc6UserId);
        detail.cc7UserName = userNames.get(detail.cc7UserId);
        detail.uploadedFiles = getCaseFiles(c.Id);
        return detail;
    }

    // 参照可能な既存Filesを表示し、商談なしで登録したファイルのみ削除対象とする。
    private static List<FileRow> getCaseFiles(Id caseId) {
        List<FileRow> rows = new List<FileRow>();
        for (ContentDocumentLink link : [
            SELECT ContentDocumentId, ContentDocument.LatestPublishedVersion.Title,
                   ContentDocument.LatestPublishedVersion.FileExtension,
                   ContentDocument.LatestPublishedVersion.SampleRequestFileUpload__c
            FROM ContentDocumentLink WHERE LinkedEntityId = :caseId
            ORDER BY ContentDocument.CreatedDate DESC
        ]) {
            ContentVersion version = link.ContentDocument.LatestPublishedVersion;
            if (version == null) {
                continue;
            }
            FileRow row = new FileRow();
            row.documentId = link.ContentDocumentId;
            row.removable = SFA_AcrossSampleIssueNoOppService.isManaged(version);
            row.name = version.Title + (String.isBlank(version.FileExtension) ? '' : '.' + version.FileExtension);
            rows.add(row);
        }
        return rows;
    }

    // 商談なし専用の内部処理
    public class ProductMasterInfo {
        @AuraEnabled public Id productMasterId;
        @AuraEnabled public String productMasterName;
        @AuraEnabled public String productMasterCode;
        @AuraEnabled public Boolean isSwir;
    }

    private static Boolean canReissueSampleRequest() {
        User currentUser = [
            SELECT IS_SFA_User_Type__c, Profile.Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        return (String.isNotBlank(currentUser.IS_SFA_User_Type__c)
            && currentUser.IS_SFA_User_Type__c != 'SSS_ISSFA_ViewOnly')
        || currentUser.Profile.Name == 'System Administrator'
        || currentUser.Profile.Name == 'システム管理者';
    }

    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    // 呼出元による変更が他の処理へ影響しないよう、毎回Setを生成する。
    private static Set<String> getAllowedSampleStatuses() {
        return new Set<String>{'TS', 'ES', '評価ボード', '外形サンプル'};
    }

    // 販社設定から顧客ID、顧客名、顧客略称の順でACROSS顧客を解決する。
    private static Id getAcrossCustId(AccountNmSetting__mdt setting) {
        if (setting == null) {
            return null;
        }

        // ① 顧客IDで検索する。IDが不正な場合も顧客名による検索へ進む。
        if (String.isNotBlank(setting.AcrossCustId__c)) {
            Id configuredId;
            try {
                Id candidateId = (Id) setting.AcrossCustId__c.trim();
                if (candidateId.getSObjectType() == ACROSS_CUST__c.SObjectType) {
                    configuredId = candidateId;
                }
            } catch (Exception e) {
                System.debug(LoggingLevel.WARN, 'The ACROSS customer ID format is invalid: ' + e.getMessage());
            }
            if (configuredId != null) {
                List<ACROSS_CUST__c> customers = [SELECT Id FROM ACROSS_CUST__c WHERE Id = :configuredId LIMIT 1];
                if (!customers.isEmpty()) {
                    return customers[0].Id;
                }
            }
        }

        // ② 顧客名で検索する。
        if (String.isNotBlank(setting.AcrossCustFullName__c)) {
            String customerFullName = setting.AcrossCustFullName__c.trim();
            List<ACROSS_CUST__c> customers = [
                SELECT Id FROM ACROSS_CUST__c WHERE CustomerFullName__c = :customerFullName
                ORDER BY CreatedDate DESC, Id DESC LIMIT 1
            ];
            if (!customers.isEmpty()) {
                return customers[0].Id;
            }
        }

        // ③ 顧客略称で検索する。
        if (String.isNotBlank(setting.AcrossCustName__c)) {
            String customerName = setting.AcrossCustName__c.trim();
            List<ACROSS_CUST__c> customers = [
                SELECT Id FROM ACROSS_CUST__c WHERE Name = :customerName
                ORDER BY CreatedDate DESC, Id DESC LIMIT 1
            ];
            if (!customers.isEmpty()) {
                return customers[0].Id;
            }
        }

        // 対応する顧客マスタが存在しない場合は未設定とする。
        return null;
    }

    // 公開・SSS・A/B顧客のEXACTS採用条件。
    private static Boolean hasPublicExacts(Account acc) {
        return acc != null
            && acc.EXACTSID__c != null
            && acc.EXACTSID__r != null
            && acc.EXACTSID__r.OPEN_FLG__c == '公開'
            && acc.EXACTSID__r.EXA_RES_ORG__c == 'SSS'
            && !String.isBlank(acc.EXACTSID__r.Name)
            && (acc.EXACTSID__r.Name.toUpperCase().startsWith('A') || acc.EXACTSID__r.Name.toUpperCase().startsWith('B'));
    }

    // 有効な選択リスト値を取得する。
    private static List<String> getActivePicklistValues(Schema.SObjectField fieldToken) {
        return getActivePicklistValues(fieldToken, null);
    }

    private static List<String> getActivePicklistValues(Schema.SObjectField fieldToken, Set<String> allowedValues) {
        List<String> values = new List<String>();
        for (Schema.PicklistEntry entry : fieldToken.getDescribe().getPicklistValues()) {
            if (entry.isActive() && (allowedValues == null || allowedValues.contains(entry.getValue()))) {
                values.add(entry.getValue());
            }
        }
        return values;
    }

    // 選択リストの翻訳済みLabelとAPI Valueを返す。
    private static List<PicklistOption> getActivePicklistOptions(Schema.SObjectField fieldToken, Set<String> allowedValues) {
        List<PicklistOption> options = new List<PicklistOption>();
        for (Schema.PicklistEntry entry : fieldToken.getDescribe().getPicklistValues()) {
            if (entry.isActive() && (allowedValues == null || allowedValues.contains(entry.getValue()))) {
                options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
            }
        }
        return options;
    }

    // テキスト型のユーザID一覧から氏名を一括取得する。
    private static Map<String, String> getUserNamesByTextIds(List<String> textIds) {
        Set<Id> userIds = new Set<Id>();
        for (String textId : textIds) {
            if (String.isBlank(textId)) {
                continue;
            }
            try {
                userIds.add(Id.valueOf(textId.trim()));
            } catch (Exception e) {
                // 過去データに不正なIDがあっても参照画面全体は表示する。
            }
        }
        Map<String, String> result = new Map<String, String>();
        for (User userRecord : [SELECT Id, Name FROM User WHERE Id IN :userIds]) {
            result.put(String.valueOf(userRecord.Id), userRecord.Name);
        }
        return result;
    }

    // Caseの依頼内容。商談や顧客情報には依存しない。
    private static void applyRequestValues(Case c, Decimal price, String sampleStatus, Decimal requestQty,
            Date requestDelvDate, String currencyIsoCode, String remarks) {
        c.ACROSS_REQ_PRICE__c = price;
        c.ACROSS_SMPL_ST__c = sampleStatus;
        // 国内外区分は国外固定とし、サンプルステータスに応じて事業カテゴリを設定する。
        c.ACROSS_AREA_KBN__c = '国外';
        if (sampleStatus == 'TS' || sampleStatus == 'ES' || sampleStatus == '外形サンプル') {
            c.ACROSS_JG_CTG__c = 'IS-CCD/CIS';
        } else if (sampleStatus == '評価ボード') {
            c.ACROSS_JG_CTG__c = 'CIS-HYOUKA';
        } else if (String.isBlank(sampleStatus)) {
            // サンプルステータスが未選択の場合は事業カテゴリもクリアする。
            c.ACROSS_JG_CTG__c = null;
        }
        c.ACROSS_REQ_QTY__c = requestQty;
        c.ACROSS_REQ_DELV_DATE__c = requestDelvDate;
        c.ACROSS_CURR__c = currencyIsoCode;
        c.ACROSS_REM__c = remarks;
    }

    // Caseの送信先・発行者。既存の代入順序とtrim処理を維持する。
    private static void applyRecipients(Case c, String toUserId, String cc1UserId, String cc2UserId,
            String cc3UserId, String cc4UserId, String cc5UserId, String cc6UserId, String cc7UserId) {
        c.OppoMailTo__c = toUserId.trim();
        c.OppoMailCc1__c = cc1UserId;
        c.OppoMailCc2__c = cc2UserId;
        c.OppoMailCc3__c = cc3UserId;
        c.OppoMailCc4__c = cc4UserId;
        c.OppoMailCc5__c = cc5UserId;
        c.OppoMailCc6__c = cc6UserId;
        c.OppoMailCc7__c = cc7UserId;
        c.OppoMailToSampleCreater__c = String.valueOf(UserInfo.getUserId());
    }
}
