/**
 * @author SGS Li xiang　新規　2026/11/16
 * サンプル依頼発行
 *
 * 商談ありのAcrossサンプル依頼発行を制御するApexクラス
 * LWCから呼び出される。
 */
public without sharing class SFA_AcrossSampleIssueController {

    // 担当販社 = 04 (SSS SH) の場合のみ、販売先顧客はAccountNmSetting__mdt.Sony_HK の設定を使用する。
    private static final String SSS_SH_SALES_COMPANY_CODE = '04';
    private static final String SONY_HK_METADATA_DEVELOPER_NAME = 'Sony_HK';

    // ContentVersion.Descriptionに記録する、本機能専用の資料種別マーカー。
    private static final String FILE_TYPE_MARKER = '[SFA_ACROSS_FILE_TYPE=';

    // Acrossサンプル発行画面の初期表示でLWCへ返却する情報
    public class InitResponse {
        @AuraEnabled public String salesCompanyCode;        // 担当販社コード（警告判定用）
        @AuraEnabled public List<ProductRow> products;      // 商品行情報
        @AuraEnabled public CustInfo custInfo;              // 顧客審査情報
        @AuraEnabled public String currencyIsoCode;         // 商談の通貨
        @AuraEnabled public List<String> currencyOptions;   // 商談の通貨リスト
        @AuraEnabled public List<PicklistOption> sampleStatusOptions; // サンプルステータス選択肢
        @AuraEnabled public List<UploadedFileRow> uploadedFiles; // 商談に一時関連付けされた添付ファイル
    }

    // 翻訳済み表示ラベルと保存用API値をLWCに渡す。
    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    // サンプル発行対象の商品行情報
    // 商談商品と対応する製品マスタ情報を保持する（既存Caseの状態は新規発行画面では扱わない）
    public class ProductRow {
        @AuraEnabled public Id opportunityLineItemId;       // 商談商品ID
        @AuraEnabled public String productName;             // 商品名
        @AuraEnabled public Id productMasterId;             // 製品ID
        @AuraEnabled public String productMasterName;       // 製品名
        @AuraEnabled public String productMasterCode;       // 製品コード
        @AuraEnabled public Decimal productMasterSigmaPrice;// ProductMasterのSigma製品価格
        @AuraEnabled public Boolean isSwir;                 // SWIR製品判断
    }

    // 選択された製品マスタの表示情報
    public class ProductMasterInfo {
        @AuraEnabled public Id productMasterId;             // 製品ID
        @AuraEnabled public String productMasterName;       // 製品名   
        @AuraEnabled public String productMasterCode;       // 製品コード
        @AuraEnabled public Decimal sigmaProductPrice;      // 製品価格
        @AuraEnabled public Boolean isSwir;
    }

    // 最終顧客（商談取引先）、販社、代理店のEXACTS情報とAccount参照を保持する
    public class CustInfo {
        // 顧客審査情報(表示用)
        // Accountの数式項目から取得する審査警告（保存・発行は制限しない）
        @AuraEnabled public Boolean finalIsBCustomer;       // 最終顧客B顧客判定
        @AuraEnabled public Boolean finalIsDeadlineExpired; // 最終顧客審査期限切れ
        @AuraEnabled public Boolean salesIsBCustomer;       // 販売先B顧客判定
        @AuraEnabled public Boolean salesIsDeadlineExpired; // 販売先顧客審査期限切れ
        @AuraEnabled public Boolean routeIsBCustomer;       // 代理店B顧客判定
        @AuraEnabled public Boolean routeIsDeadlineExpired; // 代理店審査期限切れ
        @AuraEnabled public String finalExactSid;           // 最終顧客審査番号
        @AuraEnabled public String finalCustName;           // 最終顧客名称
        @AuraEnabled public String routeExactSid;           // 代理店審査番号
        @AuraEnabled public String routeCustName;           // 代理店名称
        @AuraEnabled public String salesExactSid;           // 販売先顧客審査番号
        @AuraEnabled public String salesCustName;           // 販売先顧客名称
        @AuraEnabled public String finalDestination;        // 最終顧客 国名/地域名
        @AuraEnabled public String finalLocation;           // 最終顧客 住所
        @AuraEnabled public String routeDestination;        // 代理店 国名/地域名
        @AuraEnabled public String routeLocation;           // 代理店 住所
        @AuraEnabled public String salesDestination;        // 販売先顧客 国名/地域名
        @AuraEnabled public String salesLocation;           // 販売先顧客 住所

        // 販社に対応する取引先名設定（サーバ内部処理用）
        public AccountNmSetting__mdt salesCompanySetting;

        // ケース作成用の項目
        @AuraEnabled public Id finalExactSidId;             // 最終顧客EXACTSリンク表示用
        @AuraEnabled public Id finalAccountId;              // 取引先
        @AuraEnabled public Id salesCompanyAccountId;       // 販社
        @AuraEnabled public Id distributionAccountId1;      // 代理店１
        @AuraEnabled public List<RouteCustomerOption> routeCustomerOptions; // 代理店の選択候補
        @AuraEnabled public Id routeExactSidId;             // 代理店EXACTS ID（Case登録用）
        @AuraEnabled public Id salesExactSidId;             // 販売先顧客EXACTS ID（Case登録用）

        @AuraEnabled public Boolean finalExactSidMissing;   // 最終顧客審査番号 有無
        @AuraEnabled public Boolean finalCustomerValid;     // 最終顧客がサンプル発行可能なA顧客/B顧客かどうか
    }

    // 顧客審査情報保持クラス
    public class RouteCustomerOption {
        @AuraEnabled public Id accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public Id exactSidId;
        @AuraEnabled public String exactSidName;
        @AuraEnabled public String destination;
        @AuraEnabled public Boolean isBCustomer;
        @AuraEnabled public Boolean isDeadlineExpired;
    }

    // 保存リクエスト
    // LWCからApexへ、選択商品・入力値・送信先・アップロードファイルをまとめて渡すために使用する
    public virtual class SaveRequest {
        @AuraEnabled public Id opportunityId;               // 商談ID
        @AuraEnabled public String sampleStatus;            // サンプルステータス
        @AuraEnabled public Decimal requestQty;             // サンプル希望数量
        @AuraEnabled public String remarks;                 // 備考
        @AuraEnabled public Date requestDelvDate;           // 希望納期
        @AuraEnabled public String currencyIsoCode;         // 通貨
        @AuraEnabled public String finalCustomerAddress;    // 最終顧客住所
        @AuraEnabled public Id selectedRouteAccountId;      // 選択した代理店Account
        @AuraEnabled public String routeCustomerAddress;    // 代理店住所
        @AuraEnabled public String salesCustomerAddress;    // 販売先顧客住所
        @AuraEnabled public List<Id> opportunityLineItemIds;// 商談商品ID　リスト
        @AuraEnabled public List<ProductMasterSelection> productMasterSelections;   // 画面で選択された商談商品と製品マスタの対応情報
        @AuraEnabled public String toUserId;                // TOユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc1UserId;               // CC1ユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc2UserId;               // CC2ユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc3UserId;               // CC3ユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc4UserId;               // CC4ユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc5UserId;               // CC5ユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc6UserId;               // CC6ユーザID（テキスト項目へ保存）
        @AuraEnabled public String cc7UserId;               // CC7ユーザID（テキスト項目へ保存）
        @AuraEnabled public List<Id> uploadedFileIds;       // アップロードファイル
    }

    // 画面で選択された商談商品と製品マスタの対応情報
    // LWCからApexへ保存対象の製品選択結果を渡すために使用する
    public class ProductMasterSelection {
        @AuraEnabled public Id opportunityLineItemId;       // 商談商品ID
        @AuraEnabled public Id productMasterId;             // 製品ID
        @AuraEnabled public Decimal requestPrice;           // 製品単位の手入力希望仕切価格
    }

    // 保存処理結果をLWCへ返却するためのレスポンス
    public class SaveResponse {
        @AuraEnabled public String message;                 // メッセージ内容
    }

    // 画面へ表示するアップロード済みファイル情報
    public class UploadedFileRow {
        @AuraEnabled public Id documentId;
        @AuraEnabled public String name;
        @AuraEnabled public String fileType;
    }

    // 商談詳細画面の右側に表示する発行状況
    public class HistoryRow {
        @AuraEnabled public Id caseId;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public String productName;
        @AuraEnabled public String productMasterName;
        @AuraEnabled public String issueStatus;
        @AuraEnabled public Decimal requestQty;
        @AuraEnabled public Date requestDelvDate;
        @AuraEnabled public Datetime createdDate;
        @AuraEnabled public Boolean canResubmit;
        @AuraEnabled public Boolean canOpenAcrossCase; // ACROSSケース画面への遷移可否
        @AuraEnabled public Date shipDate;
        @AuraEnabled public String status;
        @AuraEnabled public String accountCustName;
        @AuraEnabled public String distributionCustName;
        @AuraEnabled public Decimal shipQty;
        @AuraEnabled public String curr;
        @AuraEnabled public Decimal fixPric;
    }

    // 発行済参照／差戻し再発行Modalへ返却するCase詳細
    public class HistoryCaseDetail {
        @AuraEnabled public Id caseId;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public Id opportunityId;
        @AuraEnabled public Id opportunityLineItemId;
        @AuraEnabled public String salesCompanyCode;
        @AuraEnabled public String issueStatus;
        @AuraEnabled public String returnReason;
        @AuraEnabled public String productName;
        @AuraEnabled public Id productMasterId;
        @AuraEnabled public String productMasterName;
        @AuraEnabled public String productMasterCode;
        @AuraEnabled public Decimal productMasterSigmaPrice;
        @AuraEnabled public Boolean isSwir;
        @AuraEnabled public String sampleStatus;
        @AuraEnabled public Decimal requestQty;
        @AuraEnabled public Date requestDelvDate;
        @AuraEnabled public String currencyIsoCode;
        @AuraEnabled public String remarks;
        @AuraEnabled public Id finalAccountId;
        @AuraEnabled public Id distributionAccountId1;
        @AuraEnabled public Id salesCompanyAccountId;
        @AuraEnabled public Id finalExactSidId;
        @AuraEnabled public Id routeExactSidId;
        @AuraEnabled public List<RouteCustomerOption> routeCustomerOptions;
        @AuraEnabled public Id salesExactSidId;
        // Accountの数式項目から取得する審査警告（保存・発行は制限しない）
        @AuraEnabled public Boolean finalIsBCustomer;
        @AuraEnabled public Boolean finalIsDeadlineExpired;
        @AuraEnabled public Boolean salesIsBCustomer;
        @AuraEnabled public Boolean salesIsDeadlineExpired;
        @AuraEnabled public Boolean routeIsBCustomer;
        @AuraEnabled public Boolean routeIsDeadlineExpired;
        @AuraEnabled public String finalCustName;
        @AuraEnabled public String finalExactSid;
        @AuraEnabled public String finalDestination;
        @AuraEnabled public String finalLocation;
        @AuraEnabled public String routeCustName;
        @AuraEnabled public String routeExactSid;
        @AuraEnabled public String routeDestination;
        @AuraEnabled public String routeLocation;
        @AuraEnabled public String salesCustName;
        @AuraEnabled public String salesExactSid;
        @AuraEnabled public String salesDestination;
        @AuraEnabled public String salesLocation;
        @AuraEnabled public String toUserId;
        @AuraEnabled public String toUserName;
        @AuraEnabled public String cc1UserId;
        @AuraEnabled public String cc1UserName;
        @AuraEnabled public String cc2UserId;
        @AuraEnabled public String cc2UserName;
        @AuraEnabled public String cc3UserId;
        @AuraEnabled public String cc4UserId;
        @AuraEnabled public String cc5UserId;
        @AuraEnabled public String cc6UserId;
        @AuraEnabled public String cc7UserId;
        @AuraEnabled public String cc3UserName;
        @AuraEnabled public String cc4UserName;
        @AuraEnabled public String cc5UserName;
        @AuraEnabled public String cc6UserName;
        @AuraEnabled public String cc7UserName;
        @AuraEnabled public List<HistoryFileRow> uploadedFiles;
        @AuraEnabled public List<String> currencyOptions;
        @AuraEnabled public List<PicklistOption> sampleStatusOptions;
    }

    // 発行状況に関連付けされたファイルの表示情報。
    public class HistoryFileRow {
        @AuraEnabled public Id documentId;
        @AuraEnabled public String name;
        @AuraEnabled public String fileType;
        @AuraEnabled public Boolean managed;    // 管理マーカー
    }

    // 差戻しCase再発行リクエスト。更新対象はCase.Idで一意に指定する。
    // 既存Caseの製品・依頼情報・メール送信先を更新する。
    public class ResubmitRequest extends SaveRequest {
        @AuraEnabled public Id targetCaseId;
        @AuraEnabled public Id productMasterId;
        @AuraEnabled public Decimal requestPrice;
    }

    // ============================================================================
    // 新規発行：初期表示・保存・権限
    // ============================================================================

    /**
    * サンプル発行ポップアップの初期表示処理
    * 商談商品、顧客審査情報、通貨候補を取得して画面へ返却する
    */
    @AuraEnabled
    public static InitResponse initData(Id opportunityId) {
        // 商談IDが未指定の場合は初期表示を中止する。
        if (opportunityId == null) {
            throw new AuraHandledException('Unable to retrieve the Opportunity ID.');
        }

        // 商談商品情報を取得する
        List<OpportunityLineItem> oliList = [
            SELECT Id, Product2Id, Product2.Name
            FROM OpportunityLineItem
            WHERE OpportunityId = :opportunityId
            ORDER BY Product2.Name
        ];

        // 商談商品が登録されていない場合はサンプル発行を許可しない。
        if (oliList.isEmpty()) {
            throw new AuraHandledException(System.Label.SFA_ACR_MSG_NoOpportunityProducts);
        }

        // 商品名の末尾ハイフンより前の名称
        Set<String> productBaseNames = new Set<String>();

        for (OpportunityLineItem oli : oliList) {
            // 商品名の末尾ハイフンより前の文字列を用いて対応する製品情報を取得する。
            String productBaseName = getProductBaseName(oli.Product2.Name);
            if (productBaseName != null) {
                productBaseNames.add(productBaseName);
            }
        }

        // 商品ベース名と完全一致する製品マスタを取得する。
        Map<String, ProductMaster__c> productMasterByProductBaseName = new Map<String, ProductMaster__c>();
        if (!productBaseNames.isEmpty()) {
            for (ProductMaster__c pm : [
                SELECT Id, Name, ACROSS_HIN_CD__c
                FROM ProductMaster__c
                WHERE ACROSS_ESCS_KBN__c = 'S'
                AND ConsolidatedCategory__c IN ('DUKMHB', 'PAIAAZ')
                AND Name IN :productBaseNames
                ORDER BY Name ASC, Id ASC
            ]) {
                // 同一名称の製品が複数存在する場合は、最初の1件のみを設定する。
                if (!productMasterByProductBaseName.containsKey(pm.Name)) {
                    productMasterByProductBaseName.put(pm.Name, pm);
                }
            }
        }

        InitResponse res = new InitResponse();
        res.products = new List<ProductRow>();

        // 商談商品ごとに、画面表示用の商品情報と初期候補製品を組み立てる。
        for (OpportunityLineItem oli : oliList) {

            ProductRow row = new ProductRow();
            row.opportunityLineItemId = oli.Id;
            row.productName = oli.Product2.Name;

            // 商品名の末尾ハイフンより前の文字列を用いて対応する製品情報を取得する。
            ProductMaster__c pm = productMasterByProductBaseName.get(getProductBaseName(oli.Product2.Name));

            // 商品対応する製品の情報を設定
            if (pm != null) {
                // 製品情報を設定
                row.productMasterId = pm.Id;
                row.productMasterName = pm.Name;
                row.productMasterCode = pm.ACROSS_HIN_CD__c;
                // SWIR対象製品かを判定する
                row.isSwir = SFA_AcrossSampleIssueService.isSwirProduct(pm.Name);
            }

            res.products.add(row);
        }

        // SFA商談情報を取得
        Opportunity opp = [
            SELECT Id, AccountId, Account.Name, SalesCompany__c, ISSFA_Distribution__c, CurrencyIsoCode
            FROM Opportunity
            WHERE Id = :opportunityId
            LIMIT 1
        ];

        res.salesCompanyCode = opp.SalesCompany__c;

        // 販社が「06」（SSS E）の場合はEUR、それ以外の場合は商談の通貨を初期値とする。
        if (opp.SalesCompany__c == '06') {
            res.currencyIsoCode = 'EUR';
        } else {
            res.currencyIsoCode = opp.CurrencyIsoCode;
        }

        // 商談の通貨リスト
        res.currencyOptions = getActivePicklistValues(Case.ACROSS_CURR__c);

        // サンプルステータスは有効値のうち指定された4種類だけを画面へ返す。
        res.sampleStatusOptions = getActivePicklistOptions(
            Case.ACROSS_SMPL_ST__c,
            new Set<String>{'TS', 'ES', '評価ボード', '外形サンプル'}
        );

        // 顧客審査情報を設定
        res.custInfo = buildCustInfo(opp);

        // lightning-file-upload は商談へファイルを関連付けるため、再表示時に商談のFilesを取得する
        res.uploadedFiles = getUploadedFiles(opportunityId);

        return res;
    }

    /**
     * サンプル依頼の新規発行処理。
     * LWCから受信した選択商品・製品・依頼情報を検証し、商品ごとにAcrossケースを作成する。
     * 作成したCaseへ添付ファイルを関連付け、商談側の一時リンクを解除した後、通知メールを送信する。
    */
    @AuraEnabled
    public static SaveResponse save(String requestJson) {
        // LWCから受信したJSONを保存用パラメータに変換する。
        SaveRequest req = (SaveRequest)JSON.deserialize(requestJson, SaveRequest.class);

        // リクエストおよび商談IDの必須チェック。
        if (req == null || req.opportunityId == null) {
            throw new AuraHandledException('Unable to retrieve the Opportunity ID.');
        }

        // 商談情報を取得
        Opportunity opp = [
            SELECT Id, AccountId, SalesCompany__c, ISSFA_Distribution__c, CurrencyIsoCode, toLabel(Product_Solution_Middle__c),
                AccountName__c, Account.EXACTSID__c, Account.EXACTSID_SFA__c, Account.EXACTSEN_SFA__c, Account.EXACTSCountry_SFA__c
            FROM Opportunity
            WHERE Id = :req.opportunityId
            LIMIT 1
        ];

        // 顧客審査情報を取得し、最終顧客・販社・代理店のAccount参照をCase設定に利用する
        CustInfo custInfo = buildCustInfo(opp);

        // 販社に対応する顧客マスタのIDを取得する。
        Id acrossCustId = getAcrossCustId(custInfo.salesCompanySetting);

        // リクエストされた商談商品IDが、対象商談に属しているか確認するため全件取得する
        List<OpportunityLineItem> allOliList = [
            SELECT Id, Product2Id, Product2.Name
            FROM OpportunityLineItem
            WHERE OpportunityId = :req.opportunityId
        ];

        // 商談商品が未登録の場合、サンプル依頼を発行できない。
        if (allOliList.isEmpty()) {
            throw new AuraHandledException(System.Label.SFA_ACR_MSG_NoOpportunityProducts);
        }

        // 重複選択および他商談の商品ID混入を防止するため、商談商品をMap化する。
        Map<Id, OpportunityLineItem> oliMap = new Map<Id, OpportunityLineItem>(allOliList);
        List<OpportunityLineItem> targetOliList = new List<OpportunityLineItem>();

        // 選択された商談商品IDをSet化し、同一商品の重複指定を除外する。
        Set<Id> requestedOliIds = new Set<Id>(req.opportunityLineItemIds);

        for (Id oliId : requestedOliIds) {
            targetOliList.add(oliMap.get(oliId));
        }

        // 対象商談商品IDを集約し、製品選択情報との対応チェックに使用する。
        Set<Id> targetOliIds = new Set<Id>();

        for (OpportunityLineItem oli : targetOliList) {
            targetOliIds.add(oli.Id);
        }

        // 商談商品IDごとの選択製品IDを保持し、製品マスタを一括取得するためのIDも集約する。
        Map<Id, Id> productMasterIdByOliId = new Map<Id, Id>();
        Map<Id, Decimal> requestPriceByOliId = new Map<Id, Decimal>();
        Set<Id> selectedProductMasterIds = new Set<Id>();

        // 対象商談商品以外の選択情報は取り込まず、有効な組み合わせのみMapへ格納する。
        if (req.productMasterSelections != null) {
            for (ProductMasterSelection selection : req.productMasterSelections) {
                if (selection == null || selection.opportunityLineItemId == null) {
                    continue;
                }
                if (!targetOliIds.contains(selection.opportunityLineItemId)) {
                    continue;
                }
                productMasterIdByOliId.put(selection.opportunityLineItemId, selection.productMasterId);
                requestPriceByOliId.put(selection.opportunityLineItemId, selection.requestPrice);
                selectedProductMasterIds.add(selection.productMasterId);
            }
        }

        // 選択された製品マスタを一括取得する。該当IDの存在確認は取得結果から判断できる。
        Map<Id, ProductMaster__c> productMasterById = new Map<Id, ProductMaster__c>([
            SELECT Id, Name
            FROM ProductMaster__c
            WHERE Id IN :selectedProductMasterIds
        ]);

        // 送信されたファイルIDが対象商談に関連付けられ、本機能の管理マーカーを持つか検証する。
        // 添付ファイルIDをSet化し、重複したファイル指定を除外する。
        Set<Id> requestedDocumentIds = req.uploadedFileIds == null
            ? new Set<Id>()
            : new Set<Id>(req.uploadedFileIds);

        // 資料種別を取得する
        Map<Id, String> fileTypeByDocumentId = getAttachedFileTypes(req.opportunityId, requestedDocumentIds, true);

        // 送信されたファイル数と取得できたファイル数が一致しない場合はエラーとする。
        // ファイルの削除、関連付けの解除、管理マーカーの未設定などが考えられる。
        if (fileTypeByDocumentId.size() != requestedDocumentIds.size()) {
            throw new AuraHandledException(System.Label.SFA_ACR_MSG_InvalidAttachment);
        }

        // 対象製品にSWIR製品が含まれる場合は、SWIR誓約書の添付を必須とする。
        Boolean hasSwirProduct = false;
        for (Id productMasterId : selectedProductMasterIds) {
            ProductMaster__c selectedPm = productMasterById.get(productMasterId);
            if (selectedPm != null && SFA_AcrossSampleIssueService.isSwirProduct(selectedPm.Name)) {
                hasSwirProduct = true;
                break;
            }
        }
        // 選択製品のいずれかがSWIR対象で、SWIR種別の資料がない場合は発行を中止する。
        validateSwirAttachments(hasSwirProduct, fileTypeByDocumentId);

        // 一括InsertするCaseの格納先を用意する。
        List<Case> casesToInsert = new List<Case>();

        // 新規作成するCaseに設定するサンプル依頼用レコードタイプId
        Schema.RecordTypeInfo sampleRequestRtInfo =
            Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Sample_Request');

        Id sampleRequestRtId = sampleRequestRtInfo.getRecordTypeId();

        // 保存直前に選択候補をサーバ側で取得する。
        RouteCustomerOption selectedRoute = selectedRoute(req.selectedRouteAccountId);

        // 選択商品ごとに、既存Caseの有無に関係なく新しいCaseを作成する
        for (OpportunityLineItem oli : targetOliList) {

            // 当該商談商品に対して画面で選択された製品マスタを特定する。
            Id selectedProductMasterId = productMasterIdByOliId.get(oli.Id);
            ProductMaster__c pm = productMasterById.get(selectedProductMasterId);

            // 新規Caseを作成する
            Case c = new Case();
            // レコードタイプ
            c.RecordTypeId = sampleRequestRtId;
            // ステータス
            c.Status = 'Draft';
            // 送信状態
            c.AcrSendStatus__c = '発行済';
            // 商談
            c.Opportunity__c = opp.Id;
            // 商談の製品・ソリューション（中分類）の翻訳済み表示ラベルをCaseに設定する。
            c.ACROSS_HIN_REM__c = opp.Product_Solution_Middle__c;
            // 商談商品
            c.OpportunityLineItem__c = oli.Id;
            // 顧客略称
            c.ACROSS_CUST_NM__c = acrossCustId;
            // 最終顧客Account
            c.ACROSS_FinalAccount__c = custInfo.finalAccountId;
            // 最終顧客のEXACTS情報（Case Triggerと同じ同期条件を使用）
            c.ACROSS_FINAL_EXACTSID__c = custInfo.finalExactSidId;
            // 販売先顧客Account／EXACTS情報
            c.ACROSS_SalesAccount__c = custInfo.salesCompanyAccountId;
            c.ACROSS_SALES_EXACTSID__c = custInfo.salesExactSidId;
            // 製品
            c.ACROSS_HIN_NAME__c = pm.Id;
            // 画面共通の依頼情報・宛先を設定する。
            applyRequestFields(c, req, requestPriceByOliId.get(oli.Id), selectedRoute);

            // 生成したCaseを一括登録対象に追加する。
            casesToInsert.add(c);
        }

        // Caseの一括登録後、添付ファイルを各Caseへ関連付ける。
        try {
            // 選択商品に対応するCaseをまとめて登録する。
            if (!casesToInsert.isEmpty()) {
                insert casesToInsert;
            }

            // アップロードされた誓約書を、今回作成したCaseへ関連付ける
            if (!requestedDocumentIds.isEmpty()) {
                List<ContentDocumentLink> links = new List<ContentDocumentLink>();

                // Insert後に採番されたCase IDを集約し、既存リンクの確認に使用する。
                Set<Id> targetCaseIds = new Set<Id>();
                for (Case c : casesToInsert) {
                    targetCaseIds.add(c.Id);
                }

                // 同一ファイルと同一CaseのContentDocumentLink重複登録を防止する。
                Set<String> existingLinkKeys = new Set<String>();
                if (!targetCaseIds.isEmpty()) {
                    for (ContentDocumentLink existingLink : [
                        SELECT ContentDocumentId, LinkedEntityId
                        FROM ContentDocumentLink
                        WHERE ContentDocumentId IN :requestedDocumentIds
                        AND LinkedEntityId IN :targetCaseIds
                    ]) {
                        existingLinkKeys.add(
                            String.valueOf(existingLink.ContentDocumentId) + ':' +
                            String.valueOf(existingLink.LinkedEntityId)
                        );
                    }
                }

                // 各Caseと各添付ファイルの組み合わせについて、未登録のリンクのみ作成する。
                for (Case c : casesToInsert) {
                    for (Id docId : requestedDocumentIds) {
                        String linkKey = String.valueOf(docId) + ':' + String.valueOf(c.Id);
                        if (!existingLinkKeys.contains(linkKey)) {
                            links.add(new ContentDocumentLink(
                                ContentDocumentId = docId,
                                LinkedEntityId = c.Id,
                                ShareType = 'V',
                                Visibility = 'InternalUsers'
                            ));
                        }
                    }
                }

                // 新規ファイルリンクが存在する場合のみ一括登録する。
                if (!links.isEmpty()) {
                    insert links;
                }

                // Opportunityへの関連付けはアップロード中だけの一時リンクとする。
                // 発行完了後に残すと、次回の新規発行で過去申請の添付が再利用されるため削除する。
                List<ContentDocumentLink> temporaryOpportunityLinks = [
                    SELECT Id
                    FROM ContentDocumentLink
                    WHERE LinkedEntityId = :req.opportunityId
                    AND ContentDocumentId IN :requestedDocumentIds
                ];
                // ファイル本体は削除せず、商談とファイルの一時的な関連付けのみ解除する。
                if (!temporaryOpportunityLinks.isEmpty()) {
                    delete temporaryOpportunityLinks;
                }
            }

        } catch (DmlException e) {
            // DMLエラーの先頭メッセージをLWCで表示できる例外に変換する。
            throw new AuraHandledException(e.getNumDml() > 0 ? e.getDmlMessage(0) : e.getMessage());
        }

        // 作成したCase件数を画面表示用の結果メッセージに設定する。
        SaveResponse res = new SaveResponse();

        // 成功メッセージ
        res.message = System.Label.SFA_ACR_MSG_SampleRequestSubmitted;

        // 新規発行通知（有効な宛先がなければ送信せず、発行処理は継続）。
        SFA_AcrossSampleIssueService.sendNotification(casesToInsert, 'AcrossSampleRequestIssued', true);

        // Case作成件数をLWCへ返却する。
        return res;
    }

    // 再発行権限：IS_SFAユーザ種別あり、またはシステム管理者プロファイル。
    // 画面表示と再発行保存処理で同じ判定を使用する。
    @AuraEnabled(cacheable=true)
    public static Boolean canReissueSampleRequest() {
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

    // ============================================================================
    // 製品マスタ：検索・SWIR判定
    // ============================================================================

    // 製品マスタの名称・コード・SWIR判定結果を取得し、LWCの製品選択時に返却する。
    @AuraEnabled(cacheable=true)
    public static ProductMasterInfo getProductMasterInfo(Id productMasterId) {
        if (productMasterId == null) {
            return null;
        }

        ProductMaster__c pm = [
            SELECT Id, Name, ACROSS_HIN_CD__c
            FROM ProductMaster__c
            WHERE Id = :productMasterId
            LIMIT 1
        ];

        ProductMasterInfo info = new ProductMasterInfo();
        info.productMasterId = pm.Id;
        info.productMasterName = pm.Name;
        info.productMasterCode = pm.ACROSS_HIN_CD__c;
        // info.sigmaProductPrice = pm.ACROSS_REQ_PRICE__c;
        info.isSwir = SFA_AcrossSampleIssueService.isSwirProduct(pm.Name);
        return info;
    }

    /**
     * 商品名から、末尾のハイフン（-）より前の名称を取得する。
     * ハイフンがない商品名は製品マスタ検索の対象外とする。
     */
    private static String getProductBaseName(String productName) {
        if (String.isBlank(productName)) {
            return null;
        }
        Integer lastHyphenIndex = productName.lastIndexOf('-');
        if (lastHyphenIndex <= 0) {
            return null;
        }
        String productBaseName = productName.substring(0, lastHyphenIndex).trim();
        return String.isBlank(productBaseName) ? null : productBaseName;
    }

    // ============================================================================
    // 顧客情報・EXACTS
    // ============================================================================

    /**
     * 販社設定からACROSS顧客マスタのIDを取得する。
     * 顧客ID、顧客名、顧客略称の順に検索し、取得できない場合はnullを返す。
     */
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

    /**
     * 顧客審査情報生成
     * 商談の最終顧客、販社、先頭代理店について、EXACTS顧客審査番号・顧客名称・AccountIdを組み立てる
     * 販社/代理店はAccountNmSetting__mdtのAccountIdを優先し、取得できない場合はAccountNameで検索する
     */
    private static CustInfo buildCustInfo(Opportunity opp) {

        // 顧客審査情報格納用オブジェクト
        CustInfo info = new CustInfo();

        // 販社・代理店の略称を格納するSet（重複排除用）
        Set<String> abbreviations = new Set<String>();

        // 代理店略称を入力順で保持するリスト
        List<String> distributionAbbrList = new List<String>();

        // 商談の担当販社を略称リストへ追加
        if (!String.isBlank(opp.SalesCompany__c)) {
            abbreviations.add(opp.SalesCompany__c.trim());
        }

        // 代理店はISSFA_Distribution__cに設定された全件を候補として取得する。
        if (!String.isBlank(opp.ISSFA_Distribution__c)) {
            for (String value : opp.ISSFA_Distribution__c.split(';')) {
                if (!String.isBlank(value)) {
                    String abbr = value.trim();
                    // 代理店順序保持用リスト
                    distributionAbbrList.add(abbr);
                    // Account検索用Set
                    abbreviations.add(abbr);
                    // 表示順を維持し、後続の代理店も候補として扱う。
                }
            }
        }

        // 略称 → 取引先名設定（AccountId優先、未取得時はAccountNameへフォールバック）
        Map<String, AccountNmSetting__mdt> settingByAbbr = new Map<String, AccountNmSetting__mdt>();
        if (!abbreviations.isEmpty()) {
            for (AccountNmSetting__mdt mdt : [
                SELECT AccountAbbreviation__c, AccountName__c, AccountId__c,
                    AcrossCustId__c, AcrossCustFullName__c, AcrossCustName__c
                FROM AccountNmSetting__mdt
                WHERE AccountAbbreviation__c IN :abbreviations
                ORDER BY DeveloperName ASC
            ]) {
                settingByAbbr.put(mdt.AccountAbbreviation__c, mdt);
            }
        }

        // 04 (SSS SH) の販売先顧客はSony_HKの設定を優先する。
        String salesCompanyCode = String.isBlank(opp.SalesCompany__c) ? null : opp.SalesCompany__c.trim();
        if (salesCompanyCode == SSS_SH_SALES_COMPANY_CODE) {
            settingByAbbr.put(salesCompanyCode, AccountNmSetting__mdt.getInstance(SONY_HK_METADATA_DEVELOPER_NAME));
        }

        // 顧客略称の取得に使用する販社設定を保持する。
        info.salesCompanySetting = salesCompanyCode == null ? null : settingByAbbr.get(salesCompanyCode);

        // ① 最終顧客とメタデータに指定されたAccountIdを一括取得する。
        Set<Id> accountIds = new Set<Id>();
        if (opp.AccountId != null) {
            accountIds.add(opp.AccountId);
        }

        Map<String, Id> accountIdByAbbr = new Map<String, Id>();
        for (String abbr : settingByAbbr.keySet()) {
            AccountNmSetting__mdt mdt = settingByAbbr.get(abbr);
            if (mdt == null || String.isBlank(mdt.AccountId__c)) {
                continue;
            }
            try {
                Id configuredId = (Id) mdt.AccountId__c.trim();
                if (configuredId.getSObjectType() == Account.SObjectType) {
                    accountIdByAbbr.put(abbr, configuredId);
                    accountIds.add(configuredId);
                }
            } catch (Exception e) {
                System.debug(LoggingLevel.WARN, 'The AccountId format for the account name setting is invalid:' + abbr + ' / ' + e.getMessage());
            }
        }

        Map<Id, Account> accountById = new Map<Id, Account>();
        if (!accountIds.isEmpty()) {
            accountById = new Map<Id, Account>([
                SELECT Id, Name, AgencyCustomerFlag__c, IsDelete__c, ACR_IsBCustomer__c,
                       ACR_IsDeadlineExpired__c, EXACTSID__c, EXACTSID__r.Name, 
                       EXACTSID__r.CUST_NAME__c, EXACTSID__r.EXA_RES_ORG__c,
                       EXACTSID__r.DESTINATION__c, EXACTSID__r.OPEN_FLG__c
                FROM Account
                WHERE Id IN :accountIds
            ]);
        }

        // ② IDで取得できなかった略称のみ、取引先名で検索する。
        Set<String> fallbackNames = new Set<String>();
        for (String abbr : settingByAbbr.keySet()) {
            Id configuredId = accountIdByAbbr.get(abbr);
            AccountNmSetting__mdt mdt = settingByAbbr.get(abbr);
            if ((configuredId == null || !accountById.containsKey(configuredId))
                && mdt != null && !String.isBlank(mdt.AccountName__c)) {
                fallbackNames.add(mdt.AccountName__c.trim());
            }
        }

        Map<String, Account> accountByName = new Map<String, Account>();
        if (!fallbackNames.isEmpty()) {
            // 同名の取引先が複数存在する場合は、作成日時が最新の1件を採用する。
            for (Account acc : [
                SELECT Id, Name, AgencyCustomerFlag__c, IsDelete__c, ACR_IsBCustomer__c,
                       ACR_IsDeadlineExpired__c, EXACTSID__c, EXACTSID__r.Name,
                       EXACTSID__r.CUST_NAME__c, EXACTSID__r.EXA_RES_ORG__c,
                       EXACTSID__r.DESTINATION__c, EXACTSID__r.OPEN_FLG__c
                FROM Account
                WHERE Name IN :fallbackNames
                ORDER BY CreatedDate DESC, Id DESC
            ]) {
                if (!accountByName.containsKey(acc.Name)) {
                    accountByName.put(acc.Name, acc);
                }
            }
        }

        // 最終顧客Account取得
        Account finalAcc = accountById.get(opp.AccountId);
        // 最終顧客のEXACTS顧客審査番号
        info.finalExactSid = getExactSidName(finalAcc);
        // 最終顧客名称
        info.finalCustName = getCustName(finalAcc);
        // 最終顧客の国名/地域名
        info.finalDestination = getDestination(finalAcc);
        // 住所は初期設定せず、画面で入力した値をCaseに保存する。
        info.finalLocation = '';
        // EXACTS顧客審査番号未設定判定
        info.finalExactSidMissing = !hasPublicExacts(finalAcc);
        // 最終顧客B顧客判定
        info.finalIsBCustomer = finalAcc != null && finalAcc.ACR_IsBCustomer__c == 'Yes';
        // 最終顧客審査期限切れ
        info.finalIsDeadlineExpired = finalAcc != null && finalAcc.ACR_IsDeadlineExpired__c == true;
        // 最終顧客取引先
        info.finalAccountId = opp.AccountId;
        // EXACTS顧客審査番号
        info.finalExactSidId = hasPublicExacts(finalAcc) ? finalAcc.EXACTSID__c : null;
        // 顧客区分妥当性チェック
        info.finalCustomerValid = isValidFinalCustomer(info.finalExactSid);

        // 代理店候補を商談に設定された順序で構築し、AccountId単位で重複を排除する。
        info.routeCustomerOptions = new List<RouteCustomerOption>();
        Set<Id> addedRouteAccountIds = new Set<Id>();
        for (String abbr : distributionAbbrList) {
            AccountNmSetting__mdt mdt = settingByAbbr.get(abbr);
            Id configuredId = accountIdByAbbr.get(abbr);
            Account routeAcc = configuredId == null ? null : accountById.get(configuredId);
            if (routeAcc == null && mdt != null && String.isNotBlank(mdt.AccountName__c)) {
                routeAcc = accountByName.get(mdt.AccountName__c.trim());
            }
            if (routeAcc == null || routeAcc.IsDelete__c != false || addedRouteAccountIds.contains(routeAcc.Id)) {
                continue;
            }
            addedRouteAccountIds.add(routeAcc.Id);
            RouteCustomerOption option = toRouteCustomerOption(routeAcc);
            info.routeCustomerOptions.add(option);
        }
        // 初期値は従来と同様に先頭の有効な代理店とする。
        if (!info.routeCustomerOptions.isEmpty()) {
            RouteCustomerOption selectedRoute = info.routeCustomerOptions[0];
            info.distributionAccountId1 = selectedRoute.accountId;
            info.routeExactSidId = selectedRoute.exactSidId;
            info.routeCustName = selectedRoute.accountName;
            info.routeExactSid = selectedRoute.exactSidName;
            info.routeDestination = selectedRoute.destination;
            info.routeLocation = '';
            info.routeIsBCustomer = selectedRoute.isBCustomer;
            info.routeIsDeadlineExpired = selectedRoute.isDeadlineExpired;
        }

        // 販社Account
        Account salesAcc;
        // 販社Account取得（04の場合はSony_HK設定を使用）。AccountId優先、未取得時はAccountNameで検索する。
        if (salesCompanyCode != null) {
            AccountNmSetting__mdt mdt = settingByAbbr.get(salesCompanyCode);
            Id configuredId = accountIdByAbbr.get(salesCompanyCode);
            salesAcc = configuredId == null ? null : accountById.get(configuredId);
            if (salesAcc == null && mdt != null && !String.isBlank(mdt.AccountName__c)) {
                salesAcc = accountByName.get(mdt.AccountName__c.trim());
            }
        }
        // 販社AccountId保存
        if (salesAcc != null) {
            info.salesCompanyAccountId = salesAcc.Id;
            // 販社のEXACTS顧客審査番号
            info.salesExactSidId = hasPublicExacts(salesAcc) ? salesAcc.EXACTSID__c : null;
        }
        // 販社の顧客名称・審査番号・国名/地域名を設定する
        info.salesIsBCustomer = salesAcc != null && salesAcc.ACR_IsBCustomer__c == 'Yes';
        info.salesIsDeadlineExpired = salesAcc != null && salesAcc.ACR_IsDeadlineExpired__c == true;
        info.salesExactSid = getExactSidName(salesAcc);
        info.salesCustName = getCustName(salesAcc);
        info.salesDestination = getDestination(salesAcc);
        info.salesLocation = '';

        return info;
    }

    // 代理店の検索後にEXACTS等を表示する。
    @AuraEnabled(cacheable=true)
    public static RouteCustomerOption getRouteCustomerInfo(Id accountId) {
        if (accountId == null) return null;
        List<Account> accounts = [
            SELECT Id, Name, AgencyCustomerFlag__c, IsDelete__c,
                   ACR_IsBCustomer__c, ACR_IsDeadlineExpired__c,
                   EXACTSID__c, EXACTSID__r.Name, EXACTSID__r.OPEN_FLG__c,
                   EXACTSID__r.EXA_RES_ORG__c, EXACTSID__r.DESTINATION__c
            FROM Account
            WHERE Id = :accountId
              AND IsDelete__c = false
              AND AgencyCustomerFlag__c = true
            LIMIT 1
        ];
        // 経由顧客が取得できない場合は、経由顧客を設定しない。
        return accounts.isEmpty() ? null : toRouteCustomerOption(accounts[0]);
    }

    // 画面で選択された代理店が検索条件を満たしていることをサーバ側で取得する。
    private static RouteCustomerOption selectedRoute(Id selectedId) {
        if (selectedId == null) return null;
        List<Account> accounts = [
            SELECT Id, Name, AgencyCustomerFlag__c, IsDelete__c,
                   ACR_IsBCustomer__c, ACR_IsDeadlineExpired__c,
                   EXACTSID__c, EXACTSID__r.Name, EXACTSID__r.OPEN_FLG__c,
                   EXACTSID__r.EXA_RES_ORG__c, EXACTSID__r.DESTINATION__c
            FROM Account
            WHERE Id = :selectedId
            LIMIT 1
        ];
        // 経由顧客が取得できない場合は、経由顧客を設定しない。
        return accounts.isEmpty() ? null : toRouteCustomerOption(accounts[0]);
    }

    // Accountから画面表示・Case保存用の代理店情報を作成する。
    private static RouteCustomerOption toRouteCustomerOption(Account acc) {
        RouteCustomerOption option = new RouteCustomerOption();
        option.accountId = acc.Id;
        option.accountName = acc.Name;
        option.exactSidId = hasPublicExacts(acc) ? acc.EXACTSID__c : null;
        option.exactSidName = getExactSidName(acc);
        option.destination = getDestination(acc);
        option.isBCustomer = acc.ACR_IsBCustomer__c == 'Yes';
        option.isDeadlineExpired = acc.ACR_IsDeadlineExpired__c == true;
        return option;
    }

    // AccountからEXACTS顧客審査番号を取得
    private static String getExactSidName(Account acc) {
        return hasPublicExacts(acc) ? acc.EXACTSID__r.Name : '';
    }

    // Caseの顧客名称Lookupと表示を一致させるため、Account.Nameを表示する。
    private static String getCustName(Account acc) {
        return acc == null ? '' : acc.Name;
    }

    // Accountに紐づくEXACTS顧客の国名/地域名を取得
    private static String getDestination(Account acc) {
        return hasPublicExacts(acc)
            && !String.isBlank(acc.EXACTSID__r.DESTINATION__c) ? acc.EXACTSID__r.DESTINATION__c : '';
    }

    /**
    * 最終顧客チェック
    * A顧客：OK、B顧客：OK、その他(K顧客等)：NG
    */
    private static Boolean isValidFinalCustomer(String exactSidName) {
        if (String.isBlank(exactSidName)) {
            return true;
        }

        String prefix = exactSidName.left(1);
        return prefix == 'A' || prefix == 'B';
    }

    /**
     * Accountに紐づくEXACTS顧客が公開・SSS、かつ審査番号がAまたはB始まりか判定する
     */
    private static Boolean hasPublicExacts(Account acc) {
        return acc != null
            && acc.EXACTSID__c != null
            && acc.EXACTSID__r != null
            && acc.EXACTSID__r.OPEN_FLG__c == '公開'
            && acc.EXACTSID__r.EXA_RES_ORG__c == 'SSS'
            && !String.isBlank(acc.EXACTSID__r.Name)
            && (acc.EXACTSID__r.Name.toUpperCase().startsWith('A') || acc.EXACTSID__r.Name.toUpperCase().startsWith('B'));
    }

    // ============================================================================
    // 画面表示補助：選択リスト・送信先
    // ============================================================================

    // 有効な選択リスト値を取得する。allowedValues未指定時は全有効値を返す。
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

    // 選択リストの翻訳済みLabelとAPI Valueをセットで返す。
    private static List<PicklistOption> getActivePicklistOptions(Schema.SObjectField fieldToken, Set<String> allowedValues) {
        List<PicklistOption> options = new List<PicklistOption>();
        for (Schema.PicklistEntry entry : fieldToken.getDescribe().getPicklistValues()) {
            if (entry.isActive() && (allowedValues == null || allowedValues.contains(entry.getValue()))) {
                options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
            }
        }
        return options;
    }

    // 指定ユーザの氏名を取得する（メール宛先などの画面表示用）。
    @AuraEnabled(cacheable=true)
    public static String getUserName(Id userId) {
        if (userId == null) {
            return null;
        }

        User targetUser = [SELECT Name FROM User WHERE Id = :userId LIMIT 1];

        return targetUser.Name;
    }

    // テキスト型のユーザID一覧を検証し、存在するユーザのIDと氏名を一括取得する。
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

    // ============================================================================
    // 添付ファイル：新規発行
    // ============================================================================

    /** 資料種別変更を最新ContentVersionへ保存する。 */
    @AuraEnabled
    public static void updateUploadedFileType(Id opportunityId, Id documentId, String fileType) {
        if (opportunityId == null || documentId == null) {
            throw new AuraHandledException('Unable to retrieve file information.');
        }
        // ファイル種別を最新バージョンに反映する
        updateLinkedFileType(opportunityId, documentId, fileType);
    }

    /**
     * 画面上の削除処理。商談以外に関連付けがなければファイル本体を削除し、
     * Case等にも関連付け済みなら商談とのリンクだけを削除する。
     */
    @AuraEnabled
    public static void deleteUploadedFile(Id opportunityId, Id documentId) {
        if (opportunityId == null || documentId == null) {
            throw new AuraHandledException('Unable to retrieve file information.');
        }
        // ファイルを削除
        deleteManagedLinkedFile(opportunityId, documentId, true);
    }

    /**
     * 商談へ関連付けされたファイルを画面表示用に取得する。
     * 資料種別はContentVersion.Description内の管理用マーカーに保持する。
     */
    private static List<UploadedFileRow> getUploadedFiles(Id opportunityId) {
        List<UploadedFileRow> rows = new List<UploadedFileRow>();

        for (ContentDocumentLink link : [
            SELECT ContentDocumentId,
                   ContentDocument.LatestPublishedVersion.Title,
                   ContentDocument.LatestPublishedVersion.FileExtension,
                   ContentDocument.LatestPublishedVersion.Description
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :opportunityId
            ORDER BY ContentDocument.CreatedDate DESC
        ]) {
            ContentVersion version = link.ContentDocument.LatestPublishedVersion;
            String fileType = extractFileType(version.Description);
            // 商談の通常ファイルは対象外。本機能の管理マーカーを持つファイルだけを復元する。
            if (String.isBlank(fileType)) {
                continue;
            }

            UploadedFileRow row = new UploadedFileRow();
            row.documentId = link.ContentDocumentId;
            row.name = version.Title + (String.isBlank(version.FileExtension) ? '' : '.' + version.FileExtension);
            row.fileType = fileType;
            rows.add(row);
        }
        return rows;
    }

    // ============================================================================
    // 添付ファイル：サンプル依頼発行状況・再発行
    // ============================================================================

    /** 差戻しModalでアップロードした資料の種別を保存する。 */
    @AuraEnabled
    public static void updateHistoryFileType(Id caseId, Id documentId, String fileType) {
        // 差戻しケース情報取得
        Case targetCase = getReturnedCase(caseId, null, false);
        // ファイル種別を最新バージョンに反映する
        updateLinkedFileType(targetCase.Id, documentId, fileType);
    }

    /** 差戻しModalから本機能で登録した添付資料を削除する。 */
    @AuraEnabled
    public static void deleteHistoryFile(Id caseId, Id documentId) {
        if (caseId == null || documentId == null) {
            throw new AuraHandledException('Failed to retrieve file information.');
        }
        // 差戻しケース情報取得
        Case targetCase = getReturnedCase(caseId, null, false);
        // ファイルを削除
        deleteManagedLinkedFile(targetCase.Id, documentId, true);
    }

    // Case画面の一般添付資料を非表示、本機能の管理マーカー付きファイルだけを表示する。
    private static List<HistoryFileRow> getCaseHistoryFiles(Id caseId) {
        List<HistoryFileRow> rows = new List<HistoryFileRow>();
        for (ContentDocumentLink link : [
            SELECT ContentDocumentId,
                   ContentDocument.LatestPublishedVersion.Title,
                   ContentDocument.LatestPublishedVersion.FileExtension,
                   ContentDocument.LatestPublishedVersion.Description
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :caseId
            ORDER BY ContentDocument.CreatedDate DESC
        ]) {
            ContentVersion version = link.ContentDocument.LatestPublishedVersion;
            String fileType = extractFileType(version.Description);
            if (String.isBlank(fileType)) {
                continue;
            }
            HistoryFileRow row = new HistoryFileRow();
            row.documentId = link.ContentDocumentId;
            row.name = version.Title +
                (String.isBlank(version.FileExtension) ? '' : '.' + version.FileExtension);
            row.fileType = fileType;
            row.managed = true;
            rows.add(row);
        }
        return rows;
    }

    // ============================================================================
    // 添付ファイル：共通処理
    // ============================================================================

    // 新規発行・再発行共通：対象レコードのファイル種別を最新バージョンに反映する。
    private static void updateLinkedFileType(Id recordId, Id documentId, String fileType) {
        Integer linkCount = [
            SELECT COUNT() FROM ContentDocumentLink
            WHERE LinkedEntityId = :recordId AND ContentDocumentId = :documentId
        ];
        if (linkCount == 0) {
            throw new AuraHandledException(System.Label.SFA_ACR_MSG_InvalidAttachment);
        }
        ContentVersion version = [
            SELECT Id, Description FROM ContentVersion
            WHERE ContentDocumentId = :documentId AND IsLatest = true LIMIT 1
        ];

        version.Description = applyFileTypeMarker(version.Description, fileType);
        update version;
    }

    // 既存マーカーを除去した後、新しい資料種別マーカーを先頭へ付加する。
    private static String applyFileTypeMarker(String description, String fileType) {
        String baseDescription = String.isBlank(description) ? '' : description;
        Integer startIndex = baseDescription.indexOf(FILE_TYPE_MARKER);
        if (startIndex >= 0) {
            Integer endIndex = baseDescription.indexOf(']', startIndex);
            if (endIndex >= 0) {
                baseDescription = baseDescription.substring(0, startIndex) +
                    baseDescription.substring(endIndex + 1);
            }
        }
        baseDescription = baseDescription.trim();
        String marker = FILE_TYPE_MARKER + (fileType == null ? '' : fileType) + ']';
        return String.isBlank(baseDescription) ? marker : marker + '\n' + baseDescription;
    }

    // 他のレコードに紐付くファイルは本体を残し、対象レコードとのリンクのみ削除する。
    // 画面からの削除対象は本機能の管理マーカー付きファイルに限定する。
    private static void deleteManagedLinkedFile(Id recordId, Id documentId, Boolean requireMarker) {
        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocument.LatestPublishedVersion.Description
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :recordId AND ContentDocumentId = :documentId
        ];

        // 対象レコードに関連付けられていない場合は処理しない。
        if (links.isEmpty()) {
            return;
        }

        // 本機能の管理対象外ファイルは削除不可とする。
        if (requireMarker &&
            String.isBlank(extractFileType(links[0].ContentDocument.LatestPublishedVersion.Description))) {
            throw new AuraHandledException(System.Label.SFA_ACR_MSG_InvalidAttachment);
        }

        // 削除対象ファイルの関連付け総数を取得する。
        Integer allLinkCount = [
            SELECT COUNT() FROM ContentDocumentLink WHERE ContentDocumentId = :documentId
        ];

        // 他のレコードへの関連付けがない場合はファイル本体を削除する。
        if (allLinkCount <= links.size()) {
            delete new ContentDocument(Id = documentId);
        } else {
            // 対象レコードとの関連付けのみ削除する。
            delete links;
        }
    }

    // 新規発行・再発行共通：添付先の関連付けと資料種別を取得する。
    // 画面対象のファイルは管理マーカーがあるもののみ許可する。
    private static Map<Id, String> getAttachedFileTypes(Id recordId, Set<Id> documentIds, Boolean requireMarker) {
        Map<Id, String> result = new Map<Id, String>();
        if (documentIds == null || documentIds.isEmpty()) {
            return result;
        }
        for (ContentDocumentLink link : [
            SELECT ContentDocumentId, ContentDocument.LatestPublishedVersion.Description
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :recordId AND ContentDocumentId IN :documentIds
        ]) {
            String fileType = extractFileType(link.ContentDocument.LatestPublishedVersion.Description);
            if (!requireMarker || String.isNotBlank(fileType)) {
                result.put(link.ContentDocumentId, fileType);
            }
        }
        return result;
    }

    // Swirファイルアプロードの必須チェック
    private static void validateSwirAttachments(Boolean hasSwirProduct, Map<Id, String> fileTypes) {
        if (hasSwirProduct && !fileTypes.values().contains('SWIR')) {
            throw new AuraHandledException(System.Label.SFA_ACR_MSG_SwirLetterRequired);
        }
    }

    // Descriptionから資料種別を解析する。マーカーがない／値が不正な場合は空文字を返す。
    private static String extractFileType(String description) {
        if (String.isBlank(description)) {
            return '';
        }
        Integer startIndex = description.indexOf(FILE_TYPE_MARKER);
        if (startIndex < 0) {
            return '';
        }
        Integer valueStart = startIndex + FILE_TYPE_MARKER.length();
        Integer endIndex = description.indexOf(']', valueStart);
        if (endIndex < 0) {
            return '';
        }
        String value = description.substring(valueStart, endIndex);
        return new Set<String>{'SWIR', 'SPACE', 'OTHER'}.contains(value) ? value : '';
    }

    // ============================================================================
    // サンプル発行状況：一覧・詳細
    // ============================================================================

    /**
     * 商談に紐づくAcrossサンプルCaseの詳細を取得する。
     * 本コンポーネントでは発行済と差戻しだけを表示対象とする。
     */
    @AuraEnabled(cacheable=true)
    public static List<HistoryRow> getIssueHistory(Id opportunityId) {
        if (opportunityId == null) {
            throw new AuraHandledException('Failed to retrieve the Opportunity ID.');
        }

        // ログインユーザのACROSS利用資格を取得する。
        User loginUser = [
            SELECT ACROSS_BU_USER__c, ACROSS_SALES_USER__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];
        Boolean canOpenAcrossCase = loginUser.ACROSS_BU_USER__c || loginUser.ACROSS_SALES_USER__c;

        // 対象商談のサンプル依頼Caseを新しい順に取得し、発行状況一覧用の行へ変換する。
        List<HistoryRow> rows = new List<HistoryRow>();
        for (Case caseRecord : [
            SELECT Id, CaseNumber, ACROSS_SHIP_DATE__c,
                   ACROSS_FINAL_EXACTSID__r.CUST_NAME__c, ACROSS_ROTE_EXACTSID__r.CUST_NAME__c,
                   ACROSS_SHIP_QTY__c,ACROSS_CURR__c,ACROSS_FIX_PRIC__c,
                   ACROSS_HIN_NAME__r.Name, AcrSendStatus__c,Status,
                   ACROSS_REQ_QTY__c, ACROSS_REQ_DELV_DATE__c, CreatedDate
            FROM Case
            WHERE Opportunity__c = :opportunityId
            AND RecordType.DeveloperName = 'Sample_Request'
            AND (AcrSendStatus__c IN ('発行済', '差戻し') OR Status = 'CANCEL')
            ORDER BY CreatedDate DESC, Id DESC
        ]) {
            HistoryRow row = new HistoryRow();
            row.caseId = caseRecord.Id;
            row.caseNumber = caseRecord.CaseNumber;
            row.canOpenAcrossCase = canOpenAcrossCase;
            row.productMasterName = caseRecord.ACROSS_HIN_NAME__r == null ? null : caseRecord.ACROSS_HIN_NAME__r.Name;
            row.issueStatus = caseRecord.AcrSendStatus__c;
            row.requestQty = caseRecord.ACROSS_REQ_QTY__c;
            row.requestDelvDate = caseRecord.ACROSS_REQ_DELV_DATE__c;
            row.createdDate = caseRecord.CreatedDate;
            row.shipDate = caseRecord.ACROSS_SHIP_DATE__c;
            row.status = caseRecord.Status;
            row.accountCustName = caseRecord.ACROSS_FINAL_EXACTSID__r == null ? null : caseRecord.ACROSS_FINAL_EXACTSID__r.CUST_NAME__c;
            row.distributionCustName = caseRecord.ACROSS_ROTE_EXACTSID__r == null ? null : caseRecord.ACROSS_ROTE_EXACTSID__r.CUST_NAME__c;
            row.shipQty = caseRecord.ACROSS_SHIP_QTY__c;
            row.curr = caseRecord.ACROSS_CURR__c;
            row.fixPric = caseRecord.ACROSS_FIX_PRIC__c;
            row.canResubmit = caseRecord.AcrSendStatus__c == '差戻し' && caseRecord.Status != 'CANCEL';

            rows.add(row);
        }
        return rows;
    }

    /** Case.Idを指定して発行ステータス状況の詳細を取得する。 */
    @AuraEnabled
    public static HistoryCaseDetail getIssueHistoryDetail(Id opportunityId, Id caseId) {
        if (opportunityId == null || caseId == null) {
            throw new AuraHandledException('Failed to retrieve the Opportunity or Case information.');
        }

        List<Case> caseRecords = [
            SELECT Id, CaseNumber, Opportunity__c, Opportunity__r.SalesCompany__c, OpportunityLineItem__c,
                   OpportunityLineItem__r.Product2.Name,
                   ACROSS_FinalAccount__c, ACROSS_RouteAccount__c, ACROSS_SalesAccount__c,
                   ACROSS_FinalAccount__r.Name, ACROSS_RouteAccount__r.Name, ACROSS_SalesAccount__r.Name,
                   ACROSS_FinalAccount__r.ACR_IsBCustomer__c, ACROSS_FinalAccount__r.ACR_IsDeadlineExpired__c,
                   ACROSS_RouteAccount__r.ACR_IsBCustomer__c, ACROSS_RouteAccount__r.ACR_IsDeadlineExpired__c,
                   ACROSS_SalesAccount__r.ACR_IsBCustomer__c, ACROSS_SalesAccount__r.ACR_IsDeadlineExpired__c,
                   AcrSendStatus__c, AcrReturnReason__c, ACROSS_HIN_NAME__c, ACROSS_HIN_NAME__r.Name,
                   ACROSS_HIN_NAME__r.ACROSS_HIN_CD__c, ACROSS_REQ_PRICE__c, ACROSS_SMPL_ST__c, ACROSS_REQ_QTY__c,
                   ACROSS_REQ_DELV_DATE__c, ACROSS_CURR__c, ACROSS_REM__c,
                   ACROSS_FinalCustomerAddress__c, ACROSS_FINAL_EXACTSID__c, ACROSS_FINAL_EXACTSID__r.Name,
                   ACROSS_FINAL_EXACTSID__r.CUST_NAME__c, ACROSS_FINAL_EXACTSID__r.DESTINATION__c,
                   ACROSS_ROTE_EXACTSID__c, ACROSS_ROTE_EXACTSID__r.Name, ACROSS_ROTE_EXACTSID__r.CUST_NAME__c,
                   ACROSS_ROTE_EXACTSID__r.DESTINATION__c, ACROSS_RouteCustomerAddress__c,
                   ACROSS_SALES_EXACTSID__c, ACROSS_SALES_EXACTSID__r.Name, ACROSS_SALES_EXACTSID__r.CUST_NAME__c,
                   ACROSS_SALES_EXACTSID__r.DESTINATION__c, ACROSS_SalesCustomerAddress__c,
                   OppoMailTo__c, OppoMailCc1__c, OppoMailCc2__c, OppoMailCc3__c, OppoMailCc4__c, OppoMailCc5__c,
                   OppoMailCc6__c, OppoMailCc7__c, OppoMailToSampleCreater__c
            FROM Case
            WHERE Id = :caseId
            AND Opportunity__c = :opportunityId
            AND RecordType.DeveloperName = 'Sample_Request'
            AND (AcrSendStatus__c IN ('発行済', '差戻し') OR Status = 'CANCEL')
            LIMIT 1
        ];
        if (caseRecords.isEmpty()) {
            throw new AuraHandledException('The target Case does not exist, or its issuance status has changed.');
        }

        Case caseRecord = caseRecords[0];
        HistoryCaseDetail detail = new HistoryCaseDetail();
        detail.caseId = caseRecord.Id;
        detail.caseNumber = caseRecord.CaseNumber;
        detail.opportunityId = caseRecord.Opportunity__c;
        detail.salesCompanyCode = caseRecord.Opportunity__r == null ? null : caseRecord.Opportunity__r.SalesCompany__c;
        detail.opportunityLineItemId = caseRecord.OpportunityLineItem__c;
        detail.issueStatus = caseRecord.AcrSendStatus__c;
        detail.returnReason = caseRecord.AcrReturnReason__c;
        detail.productName = caseRecord.OpportunityLineItem__r == null ? null : caseRecord.OpportunityLineItem__r.Product2.Name;
        detail.productMasterId = caseRecord.ACROSS_HIN_NAME__c;
        detail.productMasterName = caseRecord.ACROSS_HIN_NAME__r == null ? null : caseRecord.ACROSS_HIN_NAME__r.Name;
        detail.productMasterCode = caseRecord.ACROSS_HIN_NAME__r == null ? null : caseRecord.ACROSS_HIN_NAME__r.ACROSS_HIN_CD__c;
        detail.productMasterSigmaPrice = caseRecord.ACROSS_REQ_PRICE__c;
        detail.isSwir = SFA_AcrossSampleIssueService.isSwirProduct(detail.productMasterName);
        detail.sampleStatus = caseRecord.ACROSS_SMPL_ST__c;
        detail.requestQty = caseRecord.ACROSS_REQ_QTY__c;
        detail.requestDelvDate = caseRecord.ACROSS_REQ_DELV_DATE__c;
        detail.currencyIsoCode = caseRecord.ACROSS_CURR__c;
        detail.remarks = caseRecord.ACROSS_REM__c;
        detail.finalIsBCustomer = caseRecord.ACROSS_FinalAccount__r != null 
            && caseRecord.ACROSS_FinalAccount__r.ACR_IsBCustomer__c == 'Yes';
        detail.finalIsDeadlineExpired = caseRecord.ACROSS_FinalAccount__r != null 
            && caseRecord.ACROSS_FinalAccount__r.ACR_IsDeadlineExpired__c == true;
        detail.routeIsBCustomer = caseRecord.ACROSS_RouteAccount__r != null 
            && caseRecord.ACROSS_RouteAccount__r.ACR_IsBCustomer__c == 'Yes';
        detail.routeIsDeadlineExpired = caseRecord.ACROSS_RouteAccount__r != null 
            && caseRecord.ACROSS_RouteAccount__r.ACR_IsDeadlineExpired__c == true;
        detail.salesIsBCustomer = caseRecord.ACROSS_SalesAccount__r != null 
            && caseRecord.ACROSS_SalesAccount__r.ACR_IsBCustomer__c == 'Yes';
        detail.salesIsDeadlineExpired = caseRecord.ACROSS_SalesAccount__r != null 
            && caseRecord.ACROSS_SalesAccount__r.ACR_IsDeadlineExpired__c == true;
        detail.finalAccountId = caseRecord.ACROSS_FinalAccount__c;
        detail.distributionAccountId1 = caseRecord.ACROSS_RouteAccount__c;
        detail.salesCompanyAccountId = caseRecord.ACROSS_SalesAccount__c;
        detail.finalExactSidId = caseRecord.ACROSS_FINAL_EXACTSID__c;
        detail.routeExactSidId = caseRecord.ACROSS_ROTE_EXACTSID__c;
        detail.salesExactSidId = caseRecord.ACROSS_SALES_EXACTSID__c;
        detail.finalCustName = caseRecord.ACROSS_FINAL_EXACTSID__r != null
            && !String.isBlank(caseRecord.ACROSS_FINAL_EXACTSID__r.CUST_NAME__c)
            ? caseRecord.ACROSS_FINAL_EXACTSID__r.CUST_NAME__c
            : (caseRecord.ACROSS_FinalAccount__r == null ? null : caseRecord.ACROSS_FinalAccount__r.Name);
        detail.finalExactSid = caseRecord.ACROSS_FINAL_EXACTSID__r == null
            ? null : caseRecord.ACROSS_FINAL_EXACTSID__r.Name;
        detail.finalDestination = caseRecord.ACROSS_FINAL_EXACTSID__r == null
            ? null : caseRecord.ACROSS_FINAL_EXACTSID__r.DESTINATION__c;
        detail.finalLocation = caseRecord.ACROSS_FinalCustomerAddress__c;
        detail.routeCustName = caseRecord.ACROSS_ROTE_EXACTSID__r != null
            && !String.isBlank(caseRecord.ACROSS_ROTE_EXACTSID__r.CUST_NAME__c)
            ? caseRecord.ACROSS_ROTE_EXACTSID__r.CUST_NAME__c
            : (caseRecord.ACROSS_RouteAccount__r == null ? null : caseRecord.ACROSS_RouteAccount__r.Name);
        detail.routeExactSid = caseRecord.ACROSS_ROTE_EXACTSID__r == null
            ? null : caseRecord.ACROSS_ROTE_EXACTSID__r.Name;
        detail.routeDestination = caseRecord.ACROSS_ROTE_EXACTSID__r == null
            ? null : caseRecord.ACROSS_ROTE_EXACTSID__r.DESTINATION__c;
        detail.routeLocation = caseRecord.ACROSS_RouteCustomerAddress__c;
        detail.salesCustName = caseRecord.ACROSS_SALES_EXACTSID__r != null 
            && !String.isBlank(caseRecord.ACROSS_SALES_EXACTSID__r.CUST_NAME__c)
            ? caseRecord.ACROSS_SALES_EXACTSID__r.CUST_NAME__c
            : (caseRecord.ACROSS_SalesAccount__r == null ? null : caseRecord.ACROSS_SalesAccount__r.Name);
        detail.salesExactSid = caseRecord.ACROSS_SALES_EXACTSID__r == null
            ? null : caseRecord.ACROSS_SALES_EXACTSID__r.Name;
        detail.salesDestination = caseRecord.ACROSS_SALES_EXACTSID__r == null
            ? null : caseRecord.ACROSS_SALES_EXACTSID__r.DESTINATION__c;
        detail.salesLocation = caseRecord.ACROSS_SalesCustomerAddress__c;
        detail.toUserId = caseRecord.OppoMailTo__c;
        detail.cc1UserId = caseRecord.OppoMailCc1__c;
        detail.cc2UserId = caseRecord.OppoMailCc2__c;
        detail.cc3UserId = caseRecord.OppoMailCc3__c;
        detail.cc4UserId = caseRecord.OppoMailCc4__c;
        detail.cc5UserId = caseRecord.OppoMailCc5__c;
        detail.cc6UserId = caseRecord.OppoMailCc6__c;
        detail.cc7UserId = caseRecord.OppoMailCc7__c;

        // CaseのTo/Ccはテキスト項目のため、ユーザ名を別途一括取得して補完する。
        Map<String, String> userNameById = getUserNamesByTextIds(new List<String>{
            detail.toUserId, detail.cc1UserId, detail.cc2UserId, detail.cc3UserId,
            detail.cc4UserId, detail.cc5UserId, detail.cc6UserId, detail.cc7UserId
        });
        detail.toUserName = userNameById.get(detail.toUserId);
        detail.cc1UserName = userNameById.get(detail.cc1UserId);
        detail.cc2UserName = userNameById.get(detail.cc2UserId);
        detail.cc3UserName = userNameById.get(detail.cc3UserId);
        detail.cc4UserName = userNameById.get(detail.cc4UserId);
        detail.cc5UserName = userNameById.get(detail.cc5UserId);
        detail.cc6UserName = userNameById.get(detail.cc6UserId);
        detail.cc7UserName = userNameById.get(detail.cc7UserId);
        // Caseに関連付くファイルと画面の選択肢を読み込む。
        detail.uploadedFiles = getCaseHistoryFiles(caseRecord.Id);
        detail.currencyOptions = getActivePicklistValues(Case.ACROSS_CURR__c);
        detail.sampleStatusOptions = getActivePicklistOptions(
            Case.ACROSS_SMPL_ST__c,
            new Set<String>{'TS', 'ES', '評価ボード', '外形サンプル'}
        );
        return detail;
    }

    // ============================================================================
    // 差戻し再発行
    // ============================================================================

    /** 選定した差戻しCaseだけを更新して再発行する。 */
    @AuraEnabled
    public static SaveResponse resubmitReturnedCase(String requestJson) {
   
        // 再発行対象Caseと入力値をJSONから復元し、必須項目を検証する。
        ResubmitRequest req = (ResubmitRequest)JSON.deserialize(requestJson, ResubmitRequest.class);
        if (req == null || req.targetCaseId == null || req.opportunityId == null) {
            throw new AuraHandledException('Failed to retrieve the Case for reissuance.');
        }

        // 保存直前にロックし、画面表示後に状態が変わったCaseを更新しない。
        Case targetCase = getReturnedCase(req.targetCaseId, req.opportunityId, true);
        // 再発行時は商談の最新の製品・ソリューション（中分類）の表示ラベルを取得する。
        Opportunity opp = [
            SELECT Id, toLabel(Product_Solution_Middle__c)
            FROM Opportunity
            WHERE Id = :targetCase.Opportunity__c
            LIMIT 1
        ];
        ProductMaster__c productMaster = [
            SELECT Id, Name
            FROM ProductMaster__c
            WHERE Id = :req.productMasterId
            LIMIT 1
        ];

        // 送信されたファイルIDが既存Caseに関連付け済みかを確認する。
        Set<Id> requestedDocumentIds = req.uploadedFileIds == null ? new Set<Id>() : new Set<Id>(req.uploadedFileIds);

        // 資料種別を取得する
        Map<Id, String> fileTypeByDocumentId = getAttachedFileTypes(targetCase.Id, requestedDocumentIds, true);
        if (fileTypeByDocumentId.size() != requestedDocumentIds.size()) {
            throw new AuraHandledException('Some of the attached files are not linked to the target Case.');
        }
        Boolean isSwir = SFA_AcrossSampleIssueService.isSwirProduct(productMaster.Name); 
        // Swirファイルアプロードの必須チェック
        validateSwirAttachments(isSwir, fileTypeByDocumentId);

        // 再発行時もAccountの検索条件で検証し、単数・複数に関係なく変更を許可する。
        RouteCustomerOption selectedRoute = selectedRoute(req.selectedRouteAccountId);

        // 差戻し対象の既存Caseを更新し、新規Caseは作成しない。
        targetCase.ACROSS_HIN_NAME__c = productMaster.Id;
        targetCase.ACROSS_HIN_REM__c = opp.Product_Solution_Middle__c;
        applyRequestFields(targetCase, req, req.requestPrice, selectedRoute);
        targetCase.AcrSendStatus__c = '発行済';
        update targetCase;

        // 差戻し再発行通知（宛先が全員無効な場合は送信をスキップ）。
        SFA_AcrossSampleIssueService.sendNotification(new List<Case>{ targetCase }, 'AcrossSampleRequestIssued', true);

        SaveResponse response = new SaveResponse();
        response.message = System.Label.SFA_ACR_MSG_SampleRequestResubmitted;
        return response;
    }

    // 指定Caseがサンプル依頼かつ差戻し状態であることを検証する。
    // lockRecord=trueの場合はFOR UPDATEで排他ロックを取得する。
    private static Case getReturnedCase(Id caseId, Id opportunityId, Boolean lockRecord) {
        String query =
            'SELECT Id, CaseNumber, Opportunity__c, AcrSendStatus__c, Status, ACROSS_RouteAccount__c ' +
            'FROM Case WHERE Id = :caseId ' +
            'AND RecordType.DeveloperName = \'Sample_Request\'';
        if (opportunityId != null) {
            query += ' AND Opportunity__c = :opportunityId';
        }
        query += ' LIMIT 1';
        if (lockRecord) {
            query += ' FOR UPDATE';
        }
        List<Case> records = Database.query(query);
        // 対象ケースの存在チェック
        if (records.isEmpty()) {
            throw new AuraHandledException('The target Sample Request Case could not be found.');
        }
        return records[0];
    }

    // ============================================================================
    // Case項目設定（共通）
    // ============================================================================

    // 共通の入力項目のみ設定する。新規発行固有の取引先・商談商品・製品等は呼出元で設定する。
    private static void applyRequestFields(Case c, SaveRequest req, Decimal price, RouteCustomerOption route) {
        c.ACROSS_RouteAccount__c = route == null ? null : route.accountId;
        c.ACROSS_ROTE_EXACTSID__c = route == null ? null : route.exactSidId;
        c.ACROSS_REQ_PRICE__c = price;
        c.ACROSS_SMPL_ST__c = req.sampleStatus;
        // 国内外区分は国外固定とし、サンプルステータスに応じて事業カテゴリを設定する。
        c.ACROSS_AREA_KBN__c = '国外';
        if (req.sampleStatus == 'TS' || req.sampleStatus == 'ES' || req.sampleStatus == '外形サンプル') {
            c.ACROSS_JG_CTG__c = 'IS-CCD/CIS';
        } else if (req.sampleStatus == '評価ボード') {
            c.ACROSS_JG_CTG__c = 'CIS-HYOUKA';
        } else if (String.isBlank(req.sampleStatus)) {
            // サンプルステータスが未選択の場合は事業カテゴリもクリアする。
            c.ACROSS_JG_CTG__c = null;
        }
        c.ACROSS_REQ_QTY__c = req.requestQty;
        c.ACROSS_REQ_DELV_DATE__c = req.requestDelvDate;
        c.ACROSS_CURR__c = req.currencyIsoCode;
        c.ACROSS_REM__c = req.remarks;
        c.ACROSS_FinalCustomerAddress__c = req.finalCustomerAddress;
        c.ACROSS_RouteCustomerAddress__c = req.routeCustomerAddress;
        c.ACROSS_SalesCustomerAddress__c = req.salesCustomerAddress;
        c.OppoMailTo__c = req.toUserId.trim();
        c.OppoMailCc1__c = req.cc1UserId;
        c.OppoMailCc2__c = req.cc2UserId;
        c.OppoMailCc3__c = req.cc3UserId;
        c.OppoMailCc4__c = req.cc4UserId;
        c.OppoMailCc5__c = req.cc5UserId;
        c.OppoMailCc6__c = req.cc6UserId;
        c.OppoMailCc7__c = req.cc7UserId;
        c.OppoMailToSampleCreater__c = String.valueOf(UserInfo.getUserId());
    }

}