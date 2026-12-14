/**
* ケーストリガー機能
* @author SGS 周
* 作成日　2023-11-29
* @author SGS qiaoxin 2024/11/20 ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信
* @author SGS 張雪原 Salesforceライセンス費用最適化Step3 20250624
* @author SGS 李  響 更新 20251218 マスタ統合
* @author SGS 劉上倫 更新 20260312 ReqIDの自動採番誤り障害対応
* @author SGS 李  響 更新 20261101 SFA-ACROSS連携
**/
public class ACR_CaseTriggerHandlerForRS  extends ACR_CaseCommBaseCtrl{
    
    // 2023/11/08 マージ by zy BEGIN
    // 分納ありのリクエスト集合
    public static Set<String> parCaseSet = new Set<String>();
    // ケースでアサインしたグループ集合
    public static Map<Id,ACROSS_ASGN_GROUP__c> asignedGroupMap;
    //　アサイン待ちグループのリクエスト
    public List<Case> shareCaseList = new List<Case>();
    //　共通設定
    public CommDefine__mdt acrossCommDef = CommConst.acrossCommDef;
    // 2023/11/08 マージ by zy END
    // 2024/01/16 058 bug fixed by zy BEGIN
    private static List<Case> tempDeleteCase = new List<Case>();
    // 2024/01/16 058 bug fixed by zy END
    // 2024/01/18 074 bug fixed by zy BEGIN
    private static Set<String> hadSyncSet = new Set<String>();
    // 2024/01/18 074 bug fixed by zy END
    // 2024/01/23 083 bug fixed by zy BEGIN
    private static Set<String> parSkipChkSet = new Set<String>();
    // 2024/01/23 083 bug fixed by zy END
    // 2024/02/08 118 bug fixed by zy BEGIN
    private static Map<String,String> dlvCaseStatusMap = new Map<String,String>();
    // 2024/02/08 118 bug fixed by zy END
	/**
    * 新規前処理
    * news : 新規前のリクエスト
    **/
    public void beforeInsert(List<Case> news){
        // 2023/11/08 マージ by zy BEGIN
        // 新規の共通処理
        commInsProcess(news);
        // 2023/11/08 マージ by zy END
        // マスタ統合 Add by lixiang start
        // ACROSSケースに関連する製品の自動紐付け処理
        autoLinkProducts(news, null);
        // マスタ統合 Add by lixiang end
        // SFA-ACROSS連携 Add by lixiang start
        syncAccountAndExacts(news, null);
        // SWIR製品判定結果を設定する。
        SFA_AcrossSampleIssueService.syncSwirProduct(news, null);
        // SFA-ACROSS連携 Add by lixiang end
    }
	/**
    * 変更前処理
    * news : 変更前のリクエスト
    **/    
    public void beforeUpdate(List<Case> news, Map<Id,Case> oldMap){
        // 2023/11/08 マージ by zy BEGIN
        // 新規の共通処理
        commUpdProcess(news,oldMap);
        // 2023/11/08 マージ by zy END
        // マスタ統合 Add by lixiang start
        // ACROSSケースに関連する製品の自動紐付け処理
        autoLinkProducts(news, oldMap);
        // マスタ統合 Add by lixiang end
        // SFA-ACROSS連携 Add by lixiang start
        syncAccountAndExacts(news, oldMap);
        // SWIR製品判定結果を設定する。
        SFA_AcrossSampleIssueService.syncSwirProduct(news, oldMap);
        // SFA-ACROSS連携 Add by lixiang end
    }
	/**
    * 新規後処理
    * news : 新規後のリクエスト
    **/
    public void afterInsert(List<Case> news){
        // 新規後に共通機能
        afterInsCommonSync(news,null);
        // SFA-ACROSS連携 Add by lixiang start
        // サンプル依頼のTo/Ccおよび発行者へケース編集権限を付与する。
        SFA_AcrossSampleIssueService.syncShares(news, null);
        // SFA-ACROSS連携 Add by lixiang end
    }
    /**
     * 削除後の処理
     * olds : 削除前のリクエスト
     **/
    public void afterDelete(List<Case> olds){
        // deleteDLVCase(olds);
    }
	/**
    * 変更後処理
    * news : 変更後のリクエスト
    * oldMap : 変更前のリクエスト
    **/
    public void afterUpdate(List<Case> trgNew, Map<Id,Case> oldMap){
        System.debug('afterUpdate Start');
        // 分納同期機能
        autoSyncRelateCase(trgNew,oldMap);
        // 2023/11/08 マージ by zy BEGIN
        // ケースチームテンプレート設定
        // 2024/01/28 bug fixed by zy BEGIN
        afterShare(trgNew,oldMap);
        // 2024/01/28 bug fixed by zy END
        //再共有
        caseShareToBU(trgNew,oldMap);
        // SFA-ACROSS連携 Add by lixiang start
        // 既存の手動共有再作成処理の後に、サンプル依頼の送信先共有を反映する。
        SFA_AcrossSampleIssueService.syncShares(trgNew, oldMap);
        // サンプル依頼の回答・合意価格変更／CANCEL遷移を送信先へ通知する。
        SFA_AcrossSampleIssueService.notifySampleRequestChanged(trgNew, oldMap);
        // SFA-ACROSS連携 Add by lixiang end
        // 2023/11/08 マージ by zy END
        // 2024/01/16 058 bug fixed by zy BEGIN
        insertTempDeleteCase();
        // 2024/01/16 058 bug fixed by zy END
        // 共通変更履歴
        CommObjFieldChangeHistoryCtrl.insertFieldChangeHistory(CHANGE_HISTORY_REFRENCEFIELD,Trigger.operationType,trgNew,oldMap, CHANGE_HISTORY_METADATA);
    }
    /**
     * 新規の共通処理
     * news : ケースリスト
     **/
    public void commInsProcess(List<Case> news){
        // 分納リクエストの格納
        Map<String, List<Case>> parCases = new Map<String,List<Case>>();
        // 分納リクエストの格納
        Set<String> seqParentSet = new Set<String>();
        // 設定番号のリクエストの格納
        List<Case> autoParCaseLst = new List<Case>();
        // 製品別のリクエスト格納
        Map<String,List<Case>> prodCaseMap = new Map<String,List<Case>>();
        // コピーのリクエスト格納
        Map<String,List<Case>> copyParCaseMap = new Map<String,List<Case>>();
        User currentUser = getCurrentUser();
        // ログインしたのユーザID
        String userId = currentUser.id;
        // ログインしたのユーザ全名
        String userName = currentUser.name;
        Map<String,String> caseToGroupMap = new Map<String,String>();
        Set<String> groupNoSet = new Set<String>();
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin start
        List<Case> caseProdNotNullList = new List<Case>();
        Set<Id> productIds = new Set<Id>();
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin end
        // エラーチェックとグループリスト作成
        for (Case cs : news) {
            // 共通エラーチェック
            commErrorCheck(cs);
            // アサイングループを設定したの場合
            if (!CRM_CommonUtils.isBlank(cs.ACROSS_ASSIGN_GROUP__c)) {
                // アサイングループをケーステンプレート設定集合に追加する
                groupNoSet.add(cs.ACROSS_ASSIGN_GROUP__c);
            }
        }
        // アサイングループ集合情報を取得する
        asignedGroupMap = getAsignGroupMap(groupNoSet);
        system.debug('asignedGroupMap::' + asignedGroupMap);
        // 各格納を初期化
        for (Case cs : news) {
            // リクエスト別にユーザ権限情報を作成する
            UserRoleByCase userRole = new UserRoleByCase(currentUser,cs,null,asignedGroupMap.get(cs.ACROSS_ASSIGN_GROUP__c));
            // 共通項目設定（ユーザ権限限定）
            commSetValueByRole(userRole);
            //番号設定なしフラグ
            boolean hadSeqFlg = CRM_CommonUtils.isBlank(cs.ACROSS_REQ_ID__c);
            // 分納リクエスト
            if (cs.parentId != null){
                // 分納番号なし
                if (cs.ACROSS_PART_SEQ__c == null
                    || hadSeqFlg) {
                    // 分納リクエストを格納に追加する
                    if (!parCases.containsKey(cs.parentId)) {
                        parCases.put(cs.parentId,new List<Case>());
                    }
                    parCases.get(cs.parentId).add(cs);
                    // 番号なしの分納リクエストを追加する
                    if (hadSeqFlg) {
                        seqParentSet.add(cs.parentId);
                    }
                }
                // 分納リクエストの親Idを追加する
                parCaseSet.add(cs.parentId);
            }
            // チームメンバー追加必要フラグ
            boolean addMemberFlg = false;
            // 親リクエストの場合
            if (cs.parentId == null) {
                // 番号なしの場合
                if (CRM_CommonUtils.isBlank(cs.ACROSS_REQ_ID__c)) {
                    // ①リクエスト新規前に親ケース="NULL"　および　Req-ID＝”NULL”の場合、番号自動発行を実行されます。
                    autoParCaseLst.add(cs);
                } 
                // ①リクエスト.ステータス=  'OPEN'
                if (
                    // 2023/11/21 指摘対応 by zy BEGIN
                    (cs.Status ==  STATUS_OPEN || cs.Status == STATUS_RENTALOPEN)
                    // 2023/11/21 指摘対応 by zy END
                    // ②リクエスト.製品名 != NULL
                    &&  (!CRM_CommonUtils.isBlank(cs.ACROSS_HIN_NAME__c)
                        // ③リクエスト.事業カテゴリ != NULL
                        && !CRM_CommonUtils.isBlank(cs.ACROSS_JG_CTG__c)
                        // ④リクエスト.アサイングループ= 'NULL'
                        && CRM_CommonUtils.isBlank(cs.ACROSS_ASSIGN_GROUP__c))) {
                    // アサイングループ自動紐付けを追加する
                    shareCaseList.add(cs);
                }
                // 新規の場合、当該ユーザはMK担当者をケースチームに追加する必要がある
                addMemberFlg = true;
            }
            // ①リクエスト.製品名 != NULL
            if (!CRM_CommonUtils.isBlank(cs.ACROSS_HIN_NAME__c)) {
                //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin start
                caseProdNotNullList.add(cs);
                productIds.add(cs.ACROSS_HIN_NAME__c);
                //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin end
                // 事業カテゴリ自動設定を追加する
                if (!prodCaseMap.containsKey(cs.ACROSS_HIN_NAME__c)){
                    prodCaseMap.put(cs.ACROSS_HIN_NAME__c,new LIst<Case>());
                }
                prodCaseMap.get(cs.ACROSS_HIN_NAME__c).add(cs);
            }
            // コピーの場合
            if (!CRM_CommonUtils.isBlank(cs.COPY_FROM__c)) {
                // コピーリクエスト集合を追加する
                if (!copyParCaseMap.containsKey(cs.COPY_FROM__c)) {
                    copyParCaseMap.put(cs.COPY_FROM__c,new List<Case>());
                }
                copyParCaseMap.get(cs.COPY_FROM__c).add(cs);
                // コピーの場合、当該ユーザはMK担当者をケースチームに追加する必要がある
                addMemberFlg = true;
            }
            system.debug('addMemberFlg:::' + addMemberFlg);
            // 2023/10/17 要件変更作成ユーザがMK担当者を自動作成 by zy BEGIN
            // チームメンバー追加必要フラグがTRUEの場合
            if (addMemberFlg) {
                // MK担当者を追加する
                if (CRM_CommonUtils.isBlank(cs.ACROSS_MK_PIC_USRID_LIST__c)){
                    cs.ACROSS_MK_PIC_USRID_LIST__c = userId;
                    cs.ACROSS_MK_PIC_USR_NAME__c = userName;
                } else if (!cs.ACROSS_MK_PIC_USRID_LIST__c.contains(userId)){
                    cs.ACROSS_MK_PIC_USRID_LIST__c += ';' + userId;
                    // 2023/12/27 重複メンバー対応  by zy BEGIN;
                    cs.ACROSS_MK_PIC_USR_NAME__c = mergeContent(cs.ACROSS_MK_PIC_USR_NAME__c,userName,', ');
                    // 2023/12/27 重複メンバー対応  by zy END;
                }
            }
            system.debug('cs.ACROSS_MK_PIC_USRID_LIST__c::' + cs.ACROSS_MK_PIC_USRID_LIST__c);
            // 2023/10/17 要件変更作成ユーザがMK担当者を自動作成 by zy END
        }        
        // 指定Idのリクエスト集合
        Map<String,Case> parentSeqMap = new Map<String,Case>(); 
        // コピー先のリクエストを追加する
        if (!copyParCaseMap.isEmpty()) {
            seqParentSet.addAll(copyParCaseMap.keySet());
        }
        // 指定リクエストを作成する
        if (!seqParentSet.isEmpty()) {
            //Salesforceライセンス費用最適化Step3 ケースチーム無効担当存在ので、ACROSSケースコピーできない update by zhangxueyuan 20250625 start
            Set<String> chekcUserIds = new Set<String>();
            for (Case ca : [select id,ACROSS_REQ_ID__c,ACROSS_ADMG_OPEN__c,ACROSS_MK_PIC_USRID_LIST__c,ACROSS_EI_PIC_USRID_LIST__c,ACROSS_MK_PIC_USR_NAME__c,ACROSS_EI_PIC_USR_NAME__c from Case where id = :seqParentSet]) {
                chekcUserIds.addAll(new Set<String>(CRM_CommonUtils.nullToBlank(ca.ACROSS_MK_PIC_USRID_LIST__c).trim().deleteWhiteSpace().split(';')));
                chekcUserIds.addAll(new Set<String>(CRM_CommonUtils.nullToBlank(ca.ACROSS_EI_PIC_USRID_LIST__c).trim().deleteWhiteSpace().split(';')));
            }
            Set<String> acrossMKUserIds = new Set<String>();
            Set<String> acrossEIUserIds = new Set<String>();
            Map<String, User> activeUserMap = new Map<String, User>([SELECT Id, Name FROM User WHERE Id IN : chekcUserIds AND IsActive = true]);    
            //Salesforceライセンス費用最適化Step3 ケースチーム無効担当存在ので、ACROSSケースコピーできない update by zhangxueyuan 20250625 end
            for (Case ca : [select id,ACROSS_REQ_ID__c,ACROSS_ADMG_OPEN__c,ACROSS_MK_PIC_USRID_LIST__c,ACROSS_EI_PIC_USRID_LIST__c,ACROSS_MK_PIC_USR_NAME__c,ACROSS_EI_PIC_USR_NAME__c from Case where id = :seqParentSet]) {
                //Salesforceライセンス費用最適化Step3 ケースチーム無効担当存在ので、ACROSSケースコピーできない update by zhangxueyuan 20250625 start
                String mkUserIdListString = '';
                String mkUserNameListString = '';
                String eiUserIdListString = '';
                String eiUserNameListString = '';
                acrossMKUserIds = new Set<String>(CRM_CommonUtils.nullToBlank(ca.ACROSS_MK_PIC_USRID_LIST__c).trim().deleteWhiteSpace().split(';'));
                acrossEIUserIds = new Set<String>(CRM_CommonUtils.nullToBlank(ca.ACROSS_EI_PIC_USRID_LIST__c).trim().deleteWhiteSpace().split(';'));
                for (String mkId : acrossMKUserIds) {
                    if (!activeUserMap.isEmpty() && activeUserMap.get(mkId) != null) {
                        if (CRM_CommonUtils.isBlank(mkUserIdListString)) {
                            mkUserIdListString = mkId;
                            mkUserNameListString = activeUserMap.get(mkId).Name;
                        }else if(!mkUserIdListString.contains(mkId)){
                            mkUserIdListString += ';' + mkId;
                            mkUserNameListString += ',' + activeUserMap.get(mkId).Name;
                        }
                    }
                }
                for (String eiId : acrossEIUserIds) {
                    if (!activeUserMap.isEmpty() && activeUserMap.get(eiId) != null) {
                        if (CRM_CommonUtils.isBlank(eiUserIdListString)) {
                            eiUserIdListString = eiId;
                            eiUserNameListString = activeUserMap.get(eiId).Name;
                        }else if(!eiUserIdListString.contains(eiId)){
                            eiUserIdListString += ';' + eiId;
                            eiUserNameListString += ',' + activeUserMap.get(eiId).Name;
                        }
                    }
                }
                ca.ACROSS_MK_PIC_USRID_LIST__c = mkUserIdListString;
                ca.ACROSS_MK_PIC_USR_NAME__c = mkUserNameListString;
                ca.ACROSS_EI_PIC_USRID_LIST__c = eiUserIdListString;
                ca.ACROSS_EI_PIC_USR_NAME__c = eiUserNameListString;
                //Salesforceライセンス費用最適化Step3 ケースチーム無効担当存在ので、ACROSSケースコピーできない update by zhangxueyuan 20250625 end
                parentSeqMap.put(ca.id,ca);
            }
        }
        system.debug('parentSeqMap:::' + parentSeqMap);
        system.debug('parCases:::' + parCases);
        // 分納リクエスト対応
        partDLVRequestProcess(parCases,parentSeqMap);
        // コピーのリクエスト対応
        copyCaseProcess(copyParCaseMap,parentSeqMap);
        // 事業カテゴリ自動設定
        autoSetCategoryAndOPPPTYNO(prodCaseMap);
        // リクエスト番号自動発行処理
        // 2024/01/16 058 bug fixed by zy BEGIN
        autoIncrementReqId(autoParCaseLst,null);
        // 2024/01/16 058 bug fixed by zy END
        // アサイングループ自動紐付け
        autoAssignGroup();
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin start
        if(!caseProdNotNullList.isEmpty()){
            autoSetOPPPTYNO(caseProdNotNullList,productIds,true);
        }
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin end
    }
    /**
     * 新規の共通処理
     * news : ケースリスト
     * olds : 変更後にケースリスト
     **/
    private void commUpdProcess(List<Case> news,Map<Id,Case> oldMap) {
        // 設定番号のリクエストの格納
        List<Case> autoParCaseLst = new List<Case>();
        // 変更されたグループのリクエスト集合
        // 2024/01/28 096 bug fixed by zy BEGIN
        // Set<String> exitCaseIdSet = new set<string>();
        // 2024/01/28 096 bug fixed by zy END
        // SCK連携用リクエスト項目変更集合
        Set<String> sckUpdFields = new Set<String>();
        // ステータスは「OPEN, RentalOpen, RENTALED」の場合下記[〇]の権限を持っているのユーザは変更できます。その以外はエラーになります。
        Map<String, FieldRoleInfo> openStatusChkMap = new Map<String, FieldRoleInfo>();
        // ステータスは「Closed」の場合下記[〇]の権限を持っているのユーザは変更できます。その以外はエラーになります。
        Map<String, FieldRoleInfo> closeStatusChkMap = new Map<String, FieldRoleInfo>();
        // 製品別リクエスト集合
        Map<String,List<Case>> prodCaseMap = new Map<String,List<Case>>();
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin start
        List<Case> caseProdNotNullList = new List<Case>();
        Set<Id> productIds = new Set<Id>();
        List<Case> caseProdIsNullList = new List<Case>();
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin end
        // リクエストのアサイングループ集合
        Set<String> groupNoSet = new Set<String>();
         // 共通情報を設定
        if (acrossCommDef != null) {
            // ステータスは「OPEN, RentalOpen, RENTALED」項目情報設定を作成する
            openStatusChkMap = getFieldInfoMap(acrossCommDef.FieldLst1__c);
            // ステータスは「Closed」項目情報設定を作成する
            closeStatusChkMap = getFieldInfoMap(acrossCommDef.FieldLst2__c);
            // SCK連携用リクエスト項目変更集合を作成する
            sckUpdFields = new Set<String>(CRM_CommonUtils.nullToBlank(acrossCommDef.ListenUpdateFieldsForSCK__c).trim().deleteWhiteSpace().split(';'));
        }
        // 操作ユーザ情報を取得する
        User currentUser = getCurrentUser();
        // 2026/03/12 ReqIDの自動採番誤り障害対応 by 劉上倫 Update Begin
        // 番号の接頭語：'yyMMdd-'
        //String prefix = todayDt.forMat('YYMMdd-');
        String prefix = todayDt.forMat('yyMMdd') + '-';
        if (Test.isRunningTest()) {
            prefix = DateTime.newInstance(2025, 12, 29, 12, 0, 0).forMat('yyMMdd') + '-';
        }
        // 2026/03/12 ReqIDの自動採番誤り障害対応 by 劉上倫 Update End
        // アサイングループ集合を追加する
        for (Case cs : news) {
            // 変更前リクエスト
            Case old = oldMap.get(cs.id);
            // 共通エラーチェック
            commErrorCheck(cs);
            // アサイングループを設定したの場合
            if (!CRM_CommonUtils.isBlank(cs.ACROSS_ASSIGN_GROUP__c)) {
                // アサイングループをケーステンプレート設定集合に追加する
                groupNoSet.add(cs.ACROSS_ASSIGN_GROUP__c);
            }
            // 2024/01/09 019 bug fixed by zy BEGIN
            if (cs.ACROSS_ASSIGN_GROUP__c != old.ACROSS_ASSIGN_GROUP__c
               		&& !CRM_CommonUtils.isBlank(old.ACROSS_ASSIGN_GROUP__c)) {
                // アサイングループをケーステンプレート設定集合に追加する
                groupNoSet.add(old.ACROSS_ASSIGN_GROUP__c);
            }
            // 2024/01/09 019 bug fixed by zy END
        }
        // アサイングループ集合情報を取得する
        asignedGroupMap = getAsignGroupMap(groupNoSet);
        system.debug('asignedGroupMap::' + asignedGroupMap);
        // リクエスト処理
        for (Case cs : news) {
            // 変更前リクエスト情報
            Case old = oldMap.get(cs.id);
            // リクエスト別にユーザ権限情報を作成する
            // 2024/01/09 019 bug fixed by zy BEGIN
            UserRoleByCase userRole = new UserRoleByCase(currentUser,cs,old,asignedGroupMap.get(old.ACROSS_ASSIGN_GROUP__c));
            // 2024/01/09 019 bug fixed by zy END
            // 2023/12/04 BUG FIXED by zy BEGIN
            userRole.filterStatusChange();
            // 2023/12/04 BUG FIXED by zy END
            // 2024/02/08 118 bug fixed by zy BEGIN
            String curStatus = cs.status;
            if (dlvCaseStatusMap.containsKey(cs.id)) {
                curStatus = dlvCaseStatusMap.get(cs.id);
            }
            // 2024/02/08 118 bug fixed by zy END
            // ステータスは「OPEN, RentalOpen, RENTALED」の場合
            if (curStatus == STATUS_OPEN || curStatus == STATUS_RENTALOPEN || curStatus == STATUS_RENTALED) {
            // if (cs.status == STATUS_OPEN || cs.Status == STATUS_RENTALOPEN || cs.Status == STATUS_RENTALED) {
            // 2024/02/08 118 bug fixed by zy END   
                // ユーザ権限別にエラーチェック
                userRole.filterRoleCanChangedFields(openStatusChkMap);
            // ステータスは「Closed」の場合
            // 2024/02/08 118 bug fixed by zy BEGIN
            // } else if (cs.status == STATUS_CLOSE) {
            } else if (curStatus == STATUS_CLOSE) {
            // 2024/02/08 118 bug fixed by zy END
                // ユーザ権限別にエラーチェック
                userRole.filterRoleCanChangedFields(closeStatusChkMap);
            }
            // 2024/01/08 019 bug fixed by zy BEGIN
            // SCK連携項目が変更されたかどうかをチェックする
            // 2024/01/18 065 bug fixed by zy BEGIN
            userRole.filterChangeSCKFields(new Set<String>(sckUpdFields));
            // 2024/01/18 065 bug fixed by zy END
            // 2024/01/08 019 bug fixed by zy END
            // 共通項目設定（ユーザ権限限定）
            commSetValueByRole(userRole);
            // リクエストのステータス自動変更
            autoSetStatus(userRole);
            // アサイングループ変更場合
            // 2024/01/28 096 bug fixed by zy BEGIN
            // if(cs.ACROSS_ASSIGN_GROUP__c != old.ACROSS_ASSIGN_GROUP__c){
            //     // アサイングループ変更リクエストを追加する
            //     exitCaseIdSet.add(cs.id);
            // } else 
            if (
            // 2024/01/28 096 bug fixed by zy END
                // 2023/11/21 指摘対応 by zy BEGIN
                //　①リクエスト.ステータス= 'OPEN'  かし リクエスト.ステータス= 'RentalOpen' 
                // 2024/01/18 076 bug fixed by zy BEGIN
                (cs.Status ==  STATUS_OPEN || cs.Status == STATUS_RENTALOPEN
                	|| cs.Status == STATUS_RENTALED)
                // 2024/01/18 076 bug fixed by zy END
                // 2023/11/21 指摘対応 by zy END
                // ②リクエスト.製品名 または　リクエスト.事業カテゴリを更新します
                
                && ((cs.ACROSS_HIN_NAME__c != old.ACROSS_HIN_NAME__c 
                || cs.ACROSS_JG_CTG__c != old.ACROSS_JG_CTG__c)
                // ③リクエスト.製品名 != NULL　および　リクエスト.事業カテゴリ != NULL　および　リクエスト.アサイングループ= 'NULL'
                || (!CRM_CommonUtils.isBlank(cs.ACROSS_HIN_NAME__c)
                    && !CRM_CommonUtils.isBlank(cs.ACROSS_JG_CTG__c)
                    && CRM_CommonUtils.isBlank(cs.ACROSS_ASSIGN_GROUP__c)))) {
                // 2023/10/26 事業部クリア対応　by zy BEGIN
                // アサイングループが「NULL」を設定する
                cs.ACROSS_ASSIGN_GROUP__c = null;
                // 2023/10/26 事業部クリア対応　by zy END
                // 自動アサインリクエストを追加する
                shareCaseList.add(cs);
            }
            // 親リクエストの場合
            if (cs.parentId == null) {
                // 2024/01/26 092 bug fixed by zy BEGIN
                // 2024/01/24 089 bug fixed by zy BEGIN
                // if (cs.status == STATUS_CANCEL) {
                //     cs.ACROSS_ASSIGN_GROUP__c = null;
                // }
                // 2024/01/24 089 bug fixed by zy END
                // 2024/01/26 092 bug fixed by zy END
                // ②リクエスト変更前にステータスを「Draft」から「Draft」以外に変更し、
                // Req-IDが「当日番号」ないの場合は、番号自動発行を実行されます。
                if (cs.status != STATUS_DRAFT && old.status == STATUS_DRAFT) {
                    // ②リクエスト変更前のReq-IDに「番号の接頭語」が含まれていない場合は、番号自動発行を実行されます。
                    if (!cs.ACROSS_REQ_ID__c.startsWith(prefix)) {
                        //　番号設定のリクエストを追加する
                        autoParCaseLst.add(cs);
                    }
                }
                // 事業カテゴリ→ACROSS事業課括り.事業カテゴリ
                if (!CRM_CommonUtils.isBlank(cs.ACROSS_HIN_NAME__c)) {
                    // && CRM_CommonUtils.isBlank(cs.ACROSS_JG_CTG__c)) {
                    if (!prodCaseMap.containsKey(cs.ACROSS_HIN_NAME__c)){
                        prodCaseMap.put(cs.ACROSS_HIN_NAME__c,new LIst<Case>());
                    }
                    prodCaseMap.get(cs.ACROSS_HIN_NAME__c).add(cs);
                }
            }
            //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin start
            if(cs.Status != STATUS_CANCEL && !cs.DeleteFlg__c){
                if(cs.ACROSS_HIN_NAME__c != old.ACROSS_HIN_NAME__c){
                    if (!CRM_CommonUtils.isBlank(cs.ACROSS_HIN_NAME__c)) {
                        caseProdNotNullList.add(cs);
                        productIds.add(cs.ACROSS_HIN_NAME__c);
                    }else{
                        caseProdIsNullList.add(cs);
                    }
                }
            }
            //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin end
        }
        // 事業カテゴリ自動設定処理
        autoSetCategoryAndOPPPTYNO(prodCaseMap);
        // アサイングループ自動紐付け
        autoAssignGroup();
        // リクエスト番号自動発行処理
        // 2024/01/16 058 bug fixed by zy BEGIN
        autoIncrementReqId(autoParCaseLst,oldMap);
        // 2024/01/16 058 bug fixed by zy END
        // 2024/01/28 096 bug fixed by zy BEGIN
        // if (!exitCaseIdSet.isEmpty()) {
        //     system.debug('exitCaseIdSet::' + exitCaseIdSet);
        //     delete [select id from CaseTeamTemplateRecord where parentId = :exitCaseIdSet];
        // }
        // 2024/01/28 096 bug fixed by zy END
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin start
        if(!caseProdNotNullList.isEmpty()){
            autoSetOPPPTYNO(caseProdNotNullList,productIds,false);
        }
        if(!caseProdIsNullList.isEmpty()){
            autoSetOPPPTYNO(caseProdIsNullList,null,false);
        }
        //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin end
    }
    /**
     * 共通エラーチェック
     * cs : リクエスト情報
     **/
    private void commErrorCheck(Case cs) {
        //回答・合意納期既に入力済みなので、コピーできません
        if(cs.ACROSS_DELV_DATE__c != null && cs.ACROSS_Copy2DELVDATE__c){
            cs.addError(Label.ACROSS_MSG_090);
        }
        //回答・合意数量既に入力済みなので、コピーできません
        if(cs.ACROSS_QTY__c != null && cs.ACROSS_Copy2QTY__c){
            cs.addError(Label.ACROSS_MSG_091);
        }
        //出荷数量に入力済みなので、コピーできません
        if(cs.ACROSS_SHIP_QTY__c != null && cs.ACROSS_Copy2_SHIP_QTY__c){
            cs.addError(Label.ACROSS_MSG_092);
        }
        //出荷日(貸出日)既に入力済みなので、コピーできません
        if(cs.ACROSS_SHIP_DATE__c != null && cs.ACROSS_Copy2_SHIP_DATE__c){
            cs.addError(Label.ACROSS_MSG_093);
        }
        //顧客着予定日既に入力済みなので、コピーできません
        if(cs.ACROSS_ARRV_DATE__c != null && cs.ACROSS_Copy2_ARRV_DATE__c){
            cs.addError(Label.ACROSS_MSG_094);
        }
        // 2024/01/23 083 bug fixed by zy BEGIN
        // 分納をキャンセルするには、親ケースから実施してください。分納は削除のみできます。（分納削除すると、分納番号の空番が発生します。）
        if (cs.ACROSS_PART_DLV_FLG__c 
            && cs.parentId != null 
            && cs.status == STATUS_CANCEL 
            && !parSkipChkSet.contains(cs.id)) {
            cs.addError(Label.ACROSS_MSG_009);
        }
        // 2024/01/23 083 bug fixed by zy END
    }
    /**
     * 共通項目設定（ユーザ権限限定）
     * role : リクエスト別にユーザ権限情報
     **/
    private void commSetValueByRole(UserRoleByCase role){
        // 変更したリクエスト
        Case cs = role.cs; 
        // 変更前リクエスト
        Case old = role.old; 
        system.debug('role::' + role);
        // 新規場合
        if (old == null) {
            //納期回答者   納期合意区分
            if (cs.ACROSS_QTY__c != null || cs.ACROSS_DELV_DATE__c != null) {
                // 納期回答者 → 操作ユーザ → 共通メソッドisChange(回答・合意納期) OR 共通メソッドisChange(回答・合意納期数量)																								
                cs.ACROSS_DELV_DATE_USER__c = role.user.id;
                // 納期合意区分=True AND ユーザ.営業権限なし　AND　（共通メソッドisChange(回答・合意納期) OR 共通メソッドisChange(回答・合意納期数量))																								
                if(!role.isSales && !role.isSalesAdmin){
                    cs.ACROSS_AGR_KBN__c = FALSE;
                }
            }
            // 最終更新日(SCK連携用) →システムタイム →Metadata：共通定義(SCK連携ヘッド,SCK連絡項目設定)　定義項目を更新する時
            if(!role.user.ACROSS_TRIGGER_UNEXECUTE__c){
            	cs.ACROSS_IF_UPDATEDTIME__c = todayDt;
            }
            if (cs.ACROSS_Copy2QTY__c) {
                cs.ACROSS_Copy2QTY__c = false;
                cs.ACROSS_QTY__c = cs.ACROSS_REQ_QTY__c;
            }
            if (cs.ACROSS_Copy2DELVDATE__c) {
                cs.ACROSS_Copy2DELVDATE__c = false;
                cs.ACROSS_DELV_DATE__c = cs.ACROSS_REQ_DELV_DATE__c;
            }
            //顧客希望納期・数量最終更新日
            if (cs.ACROSS_REQ_QTY__c != null || cs.ACROSS_REQ_DELV_DATE__c != null) {
                cs.ACROSS_CUST_CHG_DATE__c = todayDt;
            }
            // ステータスが「Draft」以外およびリクエスト日ないの場合
            if (cs.status != STATUS_DRAFT && cs.ACROSS_PO_DATE__c == null) {
                // リクエスト日を当日に設定する
                cs.ACROSS_PO_DATE__c = todayDt;
            }
            //回答・合意数量:ACROSS_QTY__c 回答・合意納期:ACROSS_DELV_DATE__c
            //出荷数量にCopy ACROSS_Copy2_SHIP_QTY__c
            if (cs.ACROSS_QTY__c != null && cs.ACROSS_Copy2_SHIP_QTY__c){
                cs.ACROSS_Copy2_SHIP_QTY__c = false;
                cs.ACROSS_SHIP_QTY__c = cs.ACROSS_QTY__c;
            }
            //出荷日(貸出日)にCopy  ACROSS_Copy2_SHIP_DATE__c
            if (cs.ACROSS_DELV_DATE__c != null && cs.ACROSS_Copy2_SHIP_DATE__c) {
                cs.ACROSS_Copy2_SHIP_DATE__c = false;
                cs.ACROSS_SHIP_DATE__c = cs.ACROSS_DELV_DATE__c;
            }
            //顧客着予定日にCopy ACROSS_Copy2_ARRV_DATE__c
            if (cs.ACROSS_DELV_DATE__c != null && cs.ACROSS_Copy2_ARRV_DATE__c) {
                cs.ACROSS_Copy2_ARRV_DATE__c = false;
                cs.ACROSS_ARRV_DATE__c = cs.ACROSS_DELV_DATE__c;
            }
            // 2024/01/24 090 bug fixed by zy BEGIN
            if (cs.ACROSS_SMPL_SPEC_DATA_UMU__c == PICKLIST_VALUE_SMPLDATA_NONE && !CRM_CommonUtils.isBlank(cs.ACROSS_SMPL_SPEC_DATA_REM__c)) {
                cs.ACROSS_SMPL_SPEC_DATA_REM__c = null;
            }
            
            if (cs.ACROSS_INT_EXT_KBN__c == PICKLIST_VALUE_INTEXTKBN_EXT && !CRM_CommonUtils.isBlank(cs.ACROSS_FINA_REM__c)) {
                cs.ACROSS_FINA_REM__c = null;
            }

        // 2024/01/24 090 bug fixed by zy END
        // 変更場合
        } else {
            // 2024/01/15 054 bug fixed by zy BEGIN
            if (cs.ACROSS_Copy2QTY__c 
                && cs.ACROSS_Copy2QTY__c != old.ACROSS_Copy2QTY__c) {
                cs.ACROSS_Copy2QTY__c = false;
                cs.ACROSS_QTY__c = cs.ACROSS_REQ_QTY__c;
            }
            if (cs.ACROSS_Copy2DELVDATE__c
                && cs.ACROSS_Copy2DELVDATE__c != old.ACROSS_Copy2DELVDATE__c) {
                cs.ACROSS_Copy2DELVDATE__c = false;
                cs.ACROSS_DELV_DATE__c = cs.ACROSS_REQ_DELV_DATE__c;
            }
            //回答・合意数量:ACROSS_QTY__c 回答・合意納期:ACROSS_DELV_DATE__c
            //出荷数量にCopy ACROSS_Copy2_SHIP_QTY__c
            if (cs.ACROSS_QTY__c != null && !old.ACROSS_Copy2_SHIP_QTY__c && cs.ACROSS_Copy2_SHIP_QTY__c){
                cs.ACROSS_Copy2_SHIP_QTY__c = false;
                cs.ACROSS_SHIP_QTY__c = cs.ACROSS_QTY__c;
            }
            //出荷日(貸出日)にCopy  ACROSS_Copy2_SHIP_DATE__c
            if (cs.ACROSS_DELV_DATE__c != null && !old.ACROSS_Copy2_SHIP_DATE__c && cs.ACROSS_Copy2_SHIP_DATE__c) {
                cs.ACROSS_Copy2_SHIP_DATE__c = false;
                cs.ACROSS_SHIP_DATE__c = cs.ACROSS_DELV_DATE__c;
            }
            //顧客着予定日にCopy ACROSS_Copy2_ARRV_DATE__c
            if (cs.ACROSS_DELV_DATE__c != null && !old.ACROSS_Copy2_ARRV_DATE__c && cs.ACROSS_Copy2_ARRV_DATE__c) {
                cs.ACROSS_Copy2_ARRV_DATE__c = false;
                cs.ACROSS_ARRV_DATE__c = cs.ACROSS_DELV_DATE__c;
            }
            // 2024/01/15 054 bug fixed by zy END
            // 2024/01/09 021 bug fixed by zy BEGIN
            // 回答・合意納期  回答・合意納期数量 変更がある
            boolean isDELVChgFlg = cs.ACROSS_QTY__c != old.ACROSS_QTY__c || cs.ACROSS_DELV_DATE__c != old.ACROSS_DELV_DATE__c;
            if (isDelvChgFlg) {
                // 納期合意区分がTRUE
                if ((cs.ACROSS_AGR_KBN__c == old.ACROSS_AGR_KBN__c)
                    // 操作者が事業部ユーザ
                    && !role.isSales && !role.isSalesAdmin) {
                    cs.ACROSS_AGR_KBN__c = FALSE;
                }
                // 納期回答者 → 操作ユーザ → 共通メソッドisChange(回答・合意納期) OR 共通メソッドisChange(回答・合意納期数量) 
                if (cs.ACROSS_QTY__c != null && cs.ACROSS_DELV_DATE__c != null) {
                    cs.ACROSS_DELV_DATE_USER__c = role.user.id;
                } else {
                    cs.ACROSS_DELV_DATE_USER__c = null;
                }
            }
            
            // 2024/01/09 021 bug fixed by zy END
            system.debug('role.sckFieldChanged::' + role.sckFieldChanged);
            // 最終更新日(SCK連携用) →システムタイム →Metadata：共通定義(SCK連携ヘッド,SCK連絡項目設定)　定義項目を更新する時
            if(!role.user.ACROSS_TRIGGER_UNEXECUTE__c && role.sckFieldChanged){
                cs.ACROSS_IF_UPDATEDTIME__c = todayDt;
            }
            
            //合意納期・数量変更回数
            if(cs.ACROSS_AGR_KBN__c
                && ((cs.ACROSS_QTY__c != old.ACROSS_QTY__c && old.ACROSS_QTY__c != null) 
                    || (cs.ACROSS_DELV_DATE__c != old.ACROSS_DELV_DATE__c && old.ACROSS_DELV_DATE__c != null))){
                if(cs.ACROSS_CHG_CNT__c != null){
                    cs.ACROSS_CHG_CNT__c = cs.ACROSS_CHG_CNT__c + 1; 

                }                    
            }
            //顧客希望納期・数量最終更新日
            if( cs.ACROSS_REQ_QTY__c != old.ACROSS_REQ_QTY__c || cs.ACROSS_REQ_DELV_DATE__c != old.ACROSS_REQ_DELV_DATE__c){
                cs.ACROSS_CUST_CHG_DATE__c = todayDt;
            }
            if (cs.status != STATUS_DRAFT && old.status == STATUS_DRAFT) {
                if (cs.ACROSS_PO_DATE__c == null) {
                    cs.ACROSS_PO_DATE__c = todayDt;
                }
            }
        }
        // 2024/02/19 119 bug fixed by zy BEGIN
        cs.ACROSS_Copy2DELVDATE__c = cs.ACROSS_Copy2QTY__c = cs.ACROSS_Copy2_SHIP_QTY__c 
            = cs.ACROSS_Copy2_SHIP_DATE__c = cs.ACROSS_Copy2_ARRV_DATE__c = false;
       	// 2024/02/19 119 bug fixed by zy END
        //リクエスト種別　通常　→Sample Request 
        if( cs.ACROSS_REQ_TYPE__c ==  FIELD_REQ_TYPE_NORMAL && cs.Status == STATUS_RENTALOPEN){
           system.debug('>>>>>>>>>>>>>>通常 open');
           cs.Status = STATUS_OPEN; 
        }
        //リクエスト種別　貸出　→RentalOpen
        if(cs.ACROSS_REQ_TYPE__c == FIELD_REQ_TYPE_LEND && cs.Status == STATUS_OPEN){
           system.debug('>>>>>>>>>>>>>>貸出 Rental open');
           cs.Status = STATUS_RENTALOPEN ;
        }
    }
    /**
     * ステータス対応する項目値をチェック
     **/
    private boolean autoSetChk(Case cs) {
        // 結果フラグ
        boolean resultFlg = false;
        if (!CRM_CommonUtils.isBlank(cs.ACROSS_HIN_NAME__c)
            //希望数量
            && cs.ACROSS_REQ_QTY__c != null
            //希望納期
            && cs.ACROSS_REQ_DELV_DATE__c != null
            //サンプルステータス
            && cs.ACROSS_SMPL_ST__c != null
            //有償無償
            && cs.ACROSS_CHRG_KBN__c != null
            //評価データ有無
            && cs.ACROSS_SMPL_SPEC_DATA_UMU__c != null
            //リクエスト種別
            && cs.ACROSS_REQ_TYPE__c != null
            //内外販
            && cs.ACROSS_INT_EXT_KBN__c != null
            //国内外
            && cs.ACROSS_AREA_KBN__c != null
            //顧客名
            && cs.ACROSS_CUST_NM__c !=null
            //事業カテゴリ
            && cs.ACROSS_JG_CTG__c != null
            //事業部担当者アサイングループ
            && cs.ACROSS_ASSIGN_GROUP__c != null
            //回答・合意数量
            && cs.ACROSS_QTY__c != null
            //回答・合意納期
            && cs.ACROSS_DELV_DATE__c != null
            //納期合意区分
            && cs.ACROSS_AGR_KBN__c
            //出荷場所
            && cs.ACROSS_SHIP_LOC__c != null
            //出荷数量
            && cs.ACROSS_SHIP_QTY__c != null
            //顧客着予定日
            && cs.ACROSS_ARRV_DATE__c != null
            //出荷日（貸出日）
            && cs.ACROSS_SHIP_DATE__c!=null
        ) {
            resultFlg = true;
        }
        return resultFlg;
    }
    /**
     * 項目設定情報作成
     * info : 設定情報
     **/
    private Map<String,FieldRoleInfo> getFieldInfoMap(String info){
        // 項目権限集合
        Map<String,FieldRoleInfo> fieldMap = new Map<String,FieldRoleInfo>();
        // 項目権限を追加する
        for (String fieldSettingInfo : CRM_CommonUtils.nullToBlank(info).split(';')){
            // 項目権限情報初期化
            FieldRoleInfo field = new FieldRoleInfo(fieldSettingInfo);
            // 項目権限集合を追加
            fieldMap.put(field.fieldName,field);
        }
        return fieldMap;
    }
    /**
     * リクエストのステータス自動変更
     * role : リクエスト別にユーザ権限情報
     **/
    private void autoSetStatus(UserRoleByCase role) {
        // リクエスト情報
        Case cs = role.cs;
        // ステータス設定用項目リスト
        // 2024/02/07 bug fixed by zy BEGIN
        // Set<String> autoChangeStatusFields = new Set<String>{'ACROSS_HIN_NAME__c','ACROSS_HIN_REM__c','ACROSS_REQ_QTY__c','ACROSS_REQ_DELV_DATE__c','ACROSS_SMPL_ST__c','ACROSS_CHRG_KBN__c','ACROSS_SMPL_SPEC_DATA_UMU__c','ACROSS_REQ_TYPE__c','ACROSS_INT_EXT_KBN__c','ACROSS_AREA_KBN__c','ACROSS_CUST_NM__c','ACROSS_JG_CTG__c','ACROSS_ASSIGN_GROUP__c','ACROSS_QTY__c','ACROSS_DELV_DATE__c','ACROSS_AGR_KBN__c','ACROSS_SHIP_LOC__c','ACROSS_SHIP_DATE__c'};
        // 2024/02/07 bug fixed by zy END
        // リクエストステータスが「Draft」以外の場合
        if (cs.status != STATUS_DRAFT) {
            // 変更項目初期化
            // role.filterChangeFields(autoChangeStatusFields,FIELD_CHECK_AUTOSTATUS);
            system.debug('role::' + role.autoChangedFields);
            // 項目が変更ある
            // 2024/02/07 110 bug fixed by zy BEGIN
            // if (notNullChk(autoChangeStatusFields,cs)) {
            // ステータス対応する項目値をチェック
            // boolean commChkFlg = autoSetChk(cs);
            // system.debug('commChkFlg::' + commChkFlg);
            if (autoSetChk(cs)) {
            // 2024/02/07 110 bug fixed by zy END
                //貸出返却（貸出の場合）
                if (cs.ACROSS_REQ_TYPE__c == FIELD_REQ_TYPE_LEND) {
                    // '有償'
                    if (cs.ACROSS_CHRG_KBN__c == FIELD_CHRG_TYPE_PAID) {
                        //返却予定日（貸出の場合のみ)  
                        if (cs.ACROSS_RTN_EXPC_DATE__c != null) {
                            // 返却日 あり
                            if (cs.ACROSS_RTN_DATE__c != null 
                            // 2024/02/07 108 bug fixed by zy BEGIN
                            // 回答・合意価格 あり
                            && cs.ACROSS_FIX_PRIC__c != null
                            // 2024/02/07 108 bug fixed by zy END
                            // 2024/02/07 110 bug fixed by zy BEGIN
                            // サンプルステータス 不明　ない
                            && cs.ACROSS_SMPL_ST__c != FIELD_SMPL_ST_NOTKOWN) {
                            // 2024/02/07 110 bug fixed by zy END
                                // CLOSE→ACROSS要件定義の「Statusと項目の関係」ページ
                                cs.Status = STATUS_CLOSE;
                            // 回答・合意価格 あり
                            } else if (cs.ACROSS_FIX_PRIC__c != null) {
                                // RENTALED→クエスト種別=貸出　AND　ACROSS要件定義の「Statusと項目の関係」ページ
                                cs.Status = STATUS_RENTALED;
                            }
                        }
                    } else {
                        // 返却予定日 あり
                        if (cs.ACROSS_RTN_EXPC_DATE__c != null) {
                            // RENTALED→クエスト種別=貸出　AND　ACROSS要件定義の「Statusと項目の関係」ページ
                            cs.Status = STATUS_RENTALED;
                            // 2024/01/22 025 bug fixed by zy BEGIN
                            // 返却日 あり
                            if (cs.ACROSS_RTN_DATE__c != null
                            // 2024/02/07 110 bug fixed by zy BEGIN
                            // サンプルステータス 不明　ない
                            && cs.ACROSS_SMPL_ST__c != FIELD_SMPL_ST_NOTKOWN
                            // 2024/02/07 110 bug fixed by zy END
                            ) {
                                // CLOSE→ACROSS要件定義の「Statusと項目の関係」ページ
                                cs.Status = STATUS_CLOSE;
                            }
                            // 2024/01/22 025 bug fixed by zy END
                        }
                    }																								
                // 有償																							
                } else if (cs.ACROSS_CHRG_KBN__c == FIELD_CHRG_TYPE_PAID){
                    system.debug('cs.ACROSS_CHRG_KBN__c::' + cs.ACROSS_CHRG_KBN__c);
                    // 回答・合意価格 あり
                    if (cs.ACROSS_FIX_PRIC__c != null
                    // 2024/02/07 110 bug fixed by zy BEGIN
                    // サンプルステータス 不明　ない
                    && cs.ACROSS_SMPL_ST__c != FIELD_SMPL_ST_NOTKOWN) {
                    // 2024/02/07 110 bug fixed by zy END
                        // CLOSE→ACROSS要件定義の「Statusと項目の関係」ページ
                        cs.Status = STATUS_CLOSE;
                    }
                // 2024/02/07 110 bug fixed by zy BEGIN
                // サンプルステータス 不明　ない
                } else if (cs.ACROSS_SMPL_ST__c != FIELD_SMPL_ST_NOTKOWN){
                // 2024/02/07 110 bug fixed by zy END
                    // CLOSE→ACROSS要件定義の「Statusと項目の関係」ページ
                    cs.Status = STATUS_CLOSE;
                }
            }
            // 2024/02/07 110 bug fixed by zy BEGIN
            //}
            // 2024/02/07 110 bug fixed by zy END
        }
        //リクエスト種別　通常　→Sample Request 
        if(cs.ACROSS_REQ_TYPE__c == FIELD_REQ_TYPE_NORMAL && cs.Status == STATUS_RENTALOPEN){
           system.debug('>>>>>>>>>>>>>>通常 open');
           cs.Status = STATUS_OPEN; 
        }
        //リクエスト種別　貸出　→RentalOpen
        if(cs.ACROSS_REQ_TYPE__c == FIELD_REQ_TYPE_LEND && cs.Status == STATUS_OPEN){
           system.debug('>>>>>>>>>>>>>>貸出 Rental open');
           cs.Status = STATUS_RENTALOPEN ;
        }
    }
    /**
     * リクエスト番号自動発行処理
     * autoParCaseLst : リクエスト
     **/
    // 2024/01/16 058 bug fixed by zy BEGIN
    private void autoIncrementReqId(List<Case> autoParCaseLst,Map<Id,Case> oldMap){
    // 2024/01/16 058 bug fixed by zy END
        system.debug('autoParCaseLst:::' + autoParCaseLst);
        if (!autoParCaseLst.isEmpty()) {
            // 2026/03/12 ReqIDの自動採番誤り障害対応 by 劉上倫 Update Begin
            // 番号の接頭語：'yyMMdd-'
            //String prefix = System.now().forMat('YYMMdd-');
            String prefix = System.now().forMat('yyMMdd') + '-';
            if (Test.isRunningTest()) {
                prefix = DateTime.newInstance(2025, 12, 29, 12, 0, 0).forMat('yyMMdd') + '-';
            }
            // 2026/03/12 ReqIDの自動採番誤り障害対応 by 劉上倫 Update End
            // 曖昧soql指定
            String prefixLike = prefix + '%';
            // 曖昧soql指定
            Set<string> caseIdSet = new Set<String>();
            // 変更するのリクエストを取得する
            for (Case ca : autoParCaseLst) {
                if (ca.id != null) {
                    caseIdSet.add(ca.id);
                    // 2024/01/16 058 bug fixed by zy BEGIN
                    Case deleteCase = oldMap.get(ca.id).clone(false,false);
                    logicDeleteCase(deleteCase);
                    // deleteCase.deleteFlg__c = true;
                    // deleteCase.ownerId = '0052v00000fc2Qx';
                    // deleteCase.ACROSS_IF_UPDATEDTIME__c = todayDt;
                    tempDeleteCase.add(deleteCase);
                    // 2024/01/16 058 bug fixed by zy END
                }
            }
            // リクエストの接頭語を取得する
            // 既存番号を作成する
            String searchKey = 'ACROSS_CASE_SEQ_' + system.today().format();
            List<AutoNumber__c> numbers = [select id,number__c from AutoNumber__c where searchKey__c = :searchKey for update];
            AutoNumber__c autoNumber = null;
            Integer begInt = 0;
            if (numbers.isEmpty()) {
                // ①指定開始値を取得する
                begInt = CRM_CommonUtils.nullToIntZero(acrossCommDef.Start_number__c);
                autoNumber = new AutoNumber__c(searchKey__c = searchKey,number__c = begInt);
                Database.insert(autoNumber,false);
                numbers = [select id,number__c from AutoNumber__c where searchKey__c = :searchKey for update];
            } else {
                autoNumber = numbers[0];
            }
            begInt = CRM_CommonUtils.nullToIntZero(autoNumber.number__c);   
            // 順番番号設定
            for (Case ca : autoParCaseLst) {
                begInt++;
                // 番号を作成する
                String reqKey = prefix + CRM_CommonUtils.paddingLeftZero(CRM_CommonUtils.nullToBlank(begInt),3);
                // 作成された番号を設定する
                ca.ACROSS_REQ_ID__c =  reqKey;
            }
            autoNumber.number__c = begInt;
            update autoNumber;
        }
    }
    /**
     * 事業カテゴリ自動設定処理
     * prodCaseMap : 製品別リクエスト
     **/
    private void autoSetCategoryAndOPPPTYNO(Map<String,List<Case>> prodCaseMap){
        if (!prodCaseMap.isEmpty()) {
            Date curDt = todayDt.date();
            system.debug('prodCaseMap:::' + prodCaseMap);
            // 原価ｾﾝﾀ/元指図 → 製品マスタ.原価センタ/指図→原価ｾﾝﾀ/元指図　= NULL AND 製品名 <> NULL AND 共通メソッドisChange(製品名）																								
			// サンプル指図 → 製品マスタ.サンプル指図 → サンプル指図 = NULL AND 製品名 <> NULL AND 共通メソッドisChange(製品名）																								
            Map<String, Set<String>> masetToCtgMap = new Map<string,Set<String>>();
            for(ProductMaster__c master : [select ACROSS_HIN_CTG__c,id,ACROSS_OPPTY_NO__c,ACROSS_SMPL_OPPTY_NO__c from ProductMaster__c where id = :prodCaseMap.keySet()]){
                if (!CRM_CommonUtils.isBlank(master.ACROSS_HIN_CTG__c)) {
                    if (!masetToCtgMap.containsKey(master.ACROSS_HIN_CTG__c)) {
                        masetToCtgMap.put(master.ACROSS_HIN_CTG__c,new Set<String>());
                    }
                    masetToCtgMap.get(master.ACROSS_HIN_CTG__c).add(master.id);
                }
                // 原価ｾﾝﾀ/元指図自動設定 
                //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/11 added by qiaoxin start
                // for (Case cs : prodCaseMap.get(master.id)) {
                //     if(cs.ACROSS_OPPPTY_NO__c == null){
                //         cs.ACROSS_OPPPTY_NO__c = master.ACROSS_OPPTY_NO__c;
                //     }
                //     if(cs.ACROSS_SMPL_OPPTY_NO__c == null){
                //         cs.ACROSS_SMPL_OPPTY_NO__c = master.ACROSS_SMPL_OPPTY_NO__c;
                //     }
                // }
                //ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/11 added by qiaoxin end
            }
            system.debug('masetToCtgMap:::' + masetToCtgMap);
            Map<String,Set<String>> ctgSetMap = new Map<String,Set<String>>();
            // ACROSS事業課括り.製品カテゴリ = 4桁製品カテゴリ AND　適用開始日と適用終了日に合う
            for(ACR_JGK_BIND__c acrBind : [select id,JG_CTG__c,HIN_CTG__c from ACR_JGK_BIND__c where 
                                                            ((APP_END_DATE__c = null or APP_END_DATE__c >= :curDt) 
                                                                and (APP_STR_DATE__c = null or APP_STR_DATE__c <= :curDt)) 
                                                                and HIN_CTG__c in :masetToCtgMap.keySet()]){
                if (!ctgSetMap.containsKey(acrBind.HIN_CTG__c)) {
                    ctgSetMap.put(acrBind.HIN_CTG__c,new Set<String>());
                }
                ctgSetMap.get(acrBind.HIN_CTG__c).add(acrBind.JG_CTG__c);
            }
            //事業カテゴリ自動設定
            for (String ctgStr : ctgSetMap.keySet()) {
                //１件の場合
                if (ctgSetMap.get(ctgStr).size() > 1) {
                    continue;
                }
                String jgCTGStr = new List<String>(ctgSetMap.get(ctgStr))[0];
                if (!CRM_CommonUtils.isBlank(ctgStr) && masetToCtgMap.containsKey(ctgStr)){
                    for (String prodId : masetToCtgMap.get(ctgStr)){
                        if (prodCaseMap.containsKey(prodId)) {
                            for (Case ca : prodCaseMap.get(prodId)) {
                                // ②リクエスト.事業カテゴリ = NULL
                                if (CRM_CommonUtils.isBlank(ca.ACROSS_JG_CTG__c)){
                                    ca.ACROSS_JG_CTG__c = jgCTGStr;
                                }
                                if (
                                    // 2023/11/21 指摘対応 by zy BEGIN
                                    (ca.Status ==  STATUS_OPEN || ca.Status == STATUS_RENTALOPEN)
                                    // 2023/11/21 指摘対応 by zy END
                                    &&  (!CRM_CommonUtils.isBlank(ca.ACROSS_HIN_NAME__c)
                                        && !CRM_CommonUtils.isBlank(ca.ACROSS_JG_CTG__c)
                                        && CRM_CommonUtils.isBlank(ca.ACROSS_ASSIGN_GROUP__c))) {
                                    shareCaseList.add(ca);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    /**
     * 事業部ユーザケース共有
     * newCaseList : リクエストリスト
     * oldMap : 変更前のリクエストリスト
     **/
    public void caseShareToBU(List<Case> newCaseList,Map<Id,Case> oldMap){
        //事業カテゴリSet
        Map<String,Set<String>> categoryToCaseMap = new Map<String,Set<String>>();
        //ケース共有リスト
        List<CaseShare> caseShrList  = new List<CaseShare>();
        //事業部ユーザケース共有
        Set<String> deleteShareCaseSet = new Set<String>();
        // 共有リクエストを作成する
        for(Case cs : newCaseList){
            Case old = null;
            // 共有更新フラグ
            boolean isUpdateShareFlg = false;
            // 変更の場合
            if (oldMap != null) {
                old = oldMap.get(cs.id);
                //　事業カテゴリ変更
                isUpdateShareFlg = (cs.ACROSS_JG_CTG__c != old.ACROSS_JG_CTG__c 
                    //　ステータスへ'Draft'以外に変更場合
                    || (old.Status == STATUS_DRAFT && cs.Status != STATUS_DRAFT) 
                    //　所有者変更
                    || old.OwnerId != cs.OwnerId 
                    //　ステータスへ'Draft'に変更場合
                    || (old.Status != cs.Status && cs.Status == STATUS_DRAFT)
                    // 削除フラグ変更
                    ||(old.DeleteFlg__c != cs.DeleteFlg__c)
                    // SFA-ACROSS連携 Add by lixiang start
                    // サンプル依頼の共有対象ユーザが削除された場合、再共有する。
                    || SFA_AcrossSampleIssueService.hasRemovedRecipients(cs, old));
                    // SFA-ACROSS連携 Add by lixiang end
                //Draftから提出Or事業カテゴリ変更Orケース所有者変更
                if(isUpdateShareFlg){
                    deleteShareCaseSet.add(cs.id);
                }
            // 2024/02/28 120 bug fixed by zy BEGIN
            // 新規の場合、事業カテゴリあり
            } else if (!CRM_CommonUtils.isBlank(cs.ACROSS_JG_CTG__c)){
                isUpdateShareFlg = true;
            }
            // 削除以外の場合
            if (!cs.DeleteFlg__c 
                // ステータスがDraft以外の場合
                && cs.Status != STATUS_DRAFT 
                // 共有更新必要
                && isUpdateShareFlg 
                // 事業カテゴリーあり
                && !CRM_CommonUtils.isBlank(cs.ACROSS_JG_CTG__c)) {
            // 2024/02/28 120 bug fixed by zy END
                if (!categoryToCaseMap.containsKey(cs.ACROSS_JG_CTG__c)) {
                    categoryToCaseMap.put(cs.ACROSS_JG_CTG__c,new Set<String>());
                }
                //事業カテゴリ
                categoryToCaseMap.get(cs.ACROSS_JG_CTG__c).add(cs.id);
            }
        }
        //公開グループ名Set
        Map<String,Set<String>> groupNameMap = new Map<String,Set<String>>();
        //公開グループ名Set
        Map<String,Set<String>> groupAdminNameMap = new Map<String,Set<String>>();
        if (!categoryToCaseMap.isEmpty()) {
            // メタデータにケース共有グループ取得
            for (Across_Case_Share__mdt caseShareMdt : [SELECT ACROSS_JG_CTG__c,ACROSS_JG_CTG_GROUP__c,ACROSS_JG_CTG_GROUP_ADMIN__c 
                                                            FROM Across_Case_Share__mdt 
                                                            WHERE ACROSS_JG_CTG__c in :categoryToCaseMap.keySet()]){
                system.debug('caseShareMdt::' + caseShareMdt);
                // 当該事業カテゴリの共有グループあり
                if (categoryToCaseMap.containsKey(caseShareMdt.ACROSS_JG_CTG__c)) {
                    // 当該事業カテゴリ対応のリクエスト集合を取得する
                    Set<String> jgCTGCaseSet = categoryToCaseMap.get(caseShareMdt.ACROSS_JG_CTG__c);
                    //事業部一般ユーザグループ
                    if (!groupNameMap.containsKey(caseShareMdt.ACROSS_JG_CTG_GROUP__c)) {
                        groupNameMap.put(caseShareMdt.ACROSS_JG_CTG_GROUP__c, new Set<String>());
                    }
                    // 当該事業カテゴリ対応のグループにリクエスト集合を追加する
                    groupNameMap.get(caseShareMdt.ACROSS_JG_CTG_GROUP__c).addAll(jgCTGCaseSet);
                    //事業部事務局ユーザグループ
                    if (!groupAdminNameMap.containsKey(caseShareMdt.ACROSS_JG_CTG_GROUP_ADMIN__c)) {
                        groupAdminNameMap.put(caseShareMdt.ACROSS_JG_CTG_GROUP_ADMIN__c, new Set<String>());
                    }
                    // 当該事業カテゴリ対応の事業部事務局グループにリクエスト集合を追加する
                    groupAdminNameMap.get(caseShareMdt.ACROSS_JG_CTG_GROUP_ADMIN__c).addAll(jgCTGCaseSet);
                }
            }
            // 全て共有グループ集合
            Set<String> groupSet = new Set<String>();
            // 事業部事務局グループを追加する
            groupSet.addAll(groupAdminNameMap.keySet());
            // 事業部グループを追加する
            groupSet.addAll(groupNameMap.keySet());
            if (!groupSet.isEmpty()) {
                //公開グループDeveloperNameとIDマップ設定         
                for(Group gp : [SELECT Id,DeveloperName from Group WHERE DeveloperName in :groupSet]){
                    // 事業部グループを共有する
                    if (groupNameMap.containsKey(gp.DeveloperName)) {
                        for (String caseId : groupNameMap.get(gp.DeveloperName)) {
                            CaseShare caseShare = new CaseShare();
                            caseShare.CaseId = caseId;
                            // 参照権限
                            caseShare.CaseAccessLevel = ACESS_LEVEL_READ;           
                            caseShare.UserOrGroupId = gp.id;   
                            caseShrList.add(caseShare);
                        }
                    }
                    // 事業部事務局グループを共有する
                    if (groupAdminNameMap.containsKey(gp.DeveloperName)) {
                        for (String caseId : groupAdminNameMap.get(gp.DeveloperName)) {
                            CaseShare caseShare = new CaseShare();
                            caseShare.CaseId = caseId;
                            // 参照・編集権限
                            caseShare.CaseAccessLevel = ACESS_LEVEL_EDIT;           
                            caseShare.UserOrGroupId = gp.id;   
                            caseShrList.add(caseShare);
                        }
                    }
                }
            }
        }
        // 既存共有を削除する
        if (!deleteShareCaseSet.isEmpty()) {
            List<CaseShare> deleteCaseList = [SELECT id FROM CaseShare WHERE CaseId in :deleteShareCaseSet AND RowCause = :ROLE_ROWCAUSE_MANUAL];
            delete deleteCaseList;
        }
        //共有作成
        if (!caseShrList.isEmpty()) {
            insert caseShrList;
        }
    }
    /**
     * ケースチームテンプレート設定
     * news : ケースリスト
     **/    
    // 2024/01/28 096 bug fixed by zy BEGIN
    public void afterShare(List<Case> cases, Map<Id,Case> oldMap){
    // 2024/01/28 096 bug fixed by zy END
        // ケースチームテンプレート関連ケースのリスト
        Map<String,CaseTeamTemplateRecord> caseTempRecMap = new Map<String,CaseTeamTemplateRecord>();
        Set<String> hadGroupCase = new Set<String>();
        if (!asignedGroupMap.isEmpty()) {
            for (Case ca : cases) {
                if(!ca.DeleteFlg__c){
                    if (asignedGroupMap.containskey(ca.ACROSS_ASSIGN_GROUP__c)) {
                        ACROSS_ASGN_GROUP__c aaGroup = asignedGroupMap.get(ca.ACROSS_ASSIGN_GROUP__c);
                        hadGroupCase.add(ca.id);
                        CaseTeamTemplateRecord rec = new CaseTeamTemplateRecord(ParentId = ca.id,TeamTemplateId = aaGroup.CaseTeampId__c);
                        caseTempRecMap.put(ca.id,rec);
                    // 2024/01/28 bug fixed by zy BEGIN
                    // } else
                    }
                    // 2024/01/28 bug fixed by zy END
                }
            }
        }
        // 2024/01/28 096 bug fixed by zy BEGIN
         if (oldMap != null) {
            for (Case ca : cases) {
                Case old = oldMap.get(ca.id);
                if (old.ACROSS_ASSIGN_GROUP__c != ca.ACROSS_ASSIGN_GROUP__c) {
                    hadGroupCase.add(ca.id);
                }
            }
        }
        // 2024/01/28 096 bug fixed by zy END
        // 2023/10/26 グループ変更したの場合、既存のチームメンバーをクリアする　by zy BEGIN
        //if (!hadGroupCase.isEmpty()) {
        //     system.debug('hadGroupCase::' + hadGroupCase);
        //     delete [select id from CaseTeamTemplateRecord where parentId = :hadGroupCase];
        // }
        // 2023/10/26 グループ変更したの場合、既存のチームメンバーをクリアする　by zy END
        // if (!caseTempRecLst.isEmpty()) {
        //     insert caseTempRecLst;
        // }
        // 2024/01/31 100 bug fixed by zy BEGIN
        // ケースチームメンバーを設定する
        List<Case> memberUpdateCases = new List<Case>();
        for (Case cs : cases) {
            Case old = null;
            if (oldMap != null) {
                old = oldMap.get(cs.id);
            }
            system.debug('cs:::' + cs);
            // 新規の場合
            if ((old == null 
                    // MK、営業があり
                    && (!CRM_CommonUtils.isBlank(cs.ACROSS_MK_PIC_USRID_LIST__c ) 
                    || !CRM_CommonUtils.isBlank(cs.ACROSS_EI_PIC_USRID_LIST__c )))
                // 変更の場合
                || (old != null 
                    // MK、営業変更がある
                    && (cs.ACROSS_MK_PIC_USRID_LIST__c != old.ACROSS_MK_PIC_USRID_LIST__c
                    || cs.ACROSS_EI_PIC_USRID_LIST__c != old.ACROSS_EI_PIC_USRID_LIST__c))) {
                memberUpdateCases.add(cs);
            }
        }
        if (!memberUpdateCases.isEmpty() || !caseTempRecMap.isEmpty()) {
            // チームメンバーを刷新する
            // 2024/02/05 107 bug fixed by zy BEGIN
            ACR_TeamMemberHelper.refreshTeamMemberByCases(memberUpdateCases,hadGroupCase,caseTempRecMap);
            // 2024/02/05 107 bug fixed by zy END
        }
	    // 2024/01/31 100 bug fixed by zy END
    }
    /**
     * アサイングループ自動紐付け
     **/ 
    private void autoAssignGroup(){
        // 設定リクエストあり
        if(!shareCaseList.isEmpty()){
            // 該当リクエストで分配可能の事業カテゴリを取得する
            Map<String,List<GroupInfo>> caseGroupMap = ACR_CaseHelper.getGroupLstByCaseLst(shareCaseList);
            system.debug('caseGroupMap:::' + caseGroupMap);
            // アサイングループ自動紐付け
            for (Case ca : shareCaseList) {
                // 2023/12/10 自動紐付けルール変更対応 by zy BEGIN
                if (caseGroupMap.containsKey(ca.id)) {
                    // 製品グループ
                    GroupInfo asgnGroup;
                    // ４桁グループ
                    GroupInfo hinGroup;
                    for (GroupInfo info : caseGroupMap.get(ca.id)){
                        // 4桁以外のグールプが１つのっばい
                        if (!info.isHinGroupFlg){
                            if (asgnGroup == null) {
                                asgnGroup = info;
                            } else {
                                asgnGroup = null;
                                break;
                            }
                        // 2024/01/08 bug015 fixed by zy BEGIN
                        } else {
                            // ４桁が１つ以外の場合
                            if (hinGroup != null) {
                                // 設定なし
                                hinGroup = null;
                                break;
                            }
                            hinGroup = info;
                        }
                        // 2024/01/08 bug015 fixed by zy END
                    }
                    // 2024/01/08 bug015 fixed by zy BEGIN
                    if (asgnGroup == null && hinGroup != null) {
                        asgnGroup = hinGroup;
                    }
                    // 2024/01/08 bug015 fixed by zy END
                // 2023/12/10 自動紐付けルール変更対応 by zy END
                    system.debug('asgnGroup:::' + asgnGroup);
                    if (asgnGroup != null && !CRM_CommonUtils.isBlank(asgnGroup.tempId)) {
                        ca.ACROSS_ASSIGN_GROUP__c = asgnGroup.groupId;
                        system.debug('ca.ACROSS_ASSIGN_GROUP__c:::' + ca.ACROSS_ASSIGN_GROUP__c);
                        if (!asignedGroupMap.containsKey(ca.ACROSS_ASSIGN_GROUP__c)) {
                            asignedGroupMap.put(ca.ACROSS_ASSIGN_GROUP__c,new ACROSS_ASGN_GROUP__c(id = asgnGroup.groupId, CaseTeampId__c = asgnGroup.tempId));
                        }
                    }
                }
            }
        }
    }
    // 2023/10/25 分納同期　by zy BEGIN
    /**
     * 分納同期機能
     * news : 変更後のケースリスト
     * oldMap : 変更前のケース集合
     **/
    private void autoSyncRelateCase(List<Case> news,Map<Id,Case> oldMap) {
        // 2024/01/11 047 対応 by zy BEGIN
        if (acrossCommDef.NotSyncFlg__c) {
            return;
        }
        // 2024/01/11 047 対応 by zy END
        // 分納同期項目を取得する
        String[] fieldArr = CRM_CommonUtils.nullToBlank(acrossCommDef.Partial_SyncFields__c).trim().deleteWhiteSpace().split(';');
        // 分納先ケースの変更項目
        Map<String,Case> caseUpdFieldArr = new Map<String,Case>();
        // 2024/01/23 083 bug fixed by zy BEGIN
        Set<String> statusChgParSet = new Set<String>();
        // 2024/01/23 083 bug fixed by zy END
        // 分納ケースの変更項目を作成する
        for (Case cs : news) {
            // 分納ケースをチェックする
            if (cs.ACROSS_PART_DLV_FLG__c) {
                // 分納先ケースId
                String parentId = cs.id;
                if (cs.parentId != null) {
                    parentId = cs.parentId;
                }
                // 変更前にケースを取得する
                Case old = oldMap.get(cs.id);
                // 2024/01/23 083 bug fixed by zy BEGIN
                Set<String> caseArr = new Set<String>(fieldArr);
                if (cs.parentId == null 
                    && old.Status != cs.Status
                    && cs.Status == STATUS_CANCEL){
                    caseArr.add('Status');
                    statusChgParSet.add(cs.id);
                    system.debug('caseArr::' + caseArr);
                }
                // 分納項目をチェックする
                for (String field : caseArr) {
                // 2024/01/23 083 bug fixed by zy END
                    // 変更された項目をチェックする
                    if (old.get(field) != cs.get(field)) {
                        if (!caseUpdFieldArr.containskey(parentId)) {
                            caseUpdFieldArr.put(parentId,new Case(id = cs.id));
                        }
                        // 分納ケースの変更項目を追加する
                        caseUpdFieldArr.get(parentId).put(field,cs.get(field));
                    }
                }


            }
        }

        // 分納同期処理
        List<Case> updCases = new List<Case>();
        if (!caseUpdFieldArr.isEmpty()) {
            // 分納同期処理
            // 2024/01/16 058 bug fixed by zy BEGIN
            for (Case cs : [select id ,(select id,parentId from cases where deleteFlg__c = false) from Case where id = :caseUpdFieldArr.keySet() and deleteFlg__c = false]) {
            // 2024/01/16 058 bug fixed by zy END    
                // 変更先以外のケースを同期リストに追加する
                if (caseUpdFieldArr.containsKey(cs.id)) {
                    // ケース同期
                    Case chgCase = caseUpdFieldArr.get(cs.id);
                    system.debug('chgCase::' + chgCase);
                    // 2024/01/18 074 bug fixed by zy BEGIN
                    hadSyncSet.add(chgCase.id);
                    // 2024/01/18 074 bug fixed by zy END
                    // 同期リストを追加する
                    setCloneCase(updCases,cs,chgCase);
                    system.debug('cs.cases::' + cs.cases);
                    for (Case childCase : cs.cases) {
                        // 同期リストを追加する
                        setCloneCase(updCases,childCase,chgCase);
                        // 2024/01/23 083 bug fixed by zy BEGIN
                        if (statusChgParSet.contains(cs.id)) {
                            parSkipChkSet.add(childCase.id);
                        }
                        // 2024/01/23 083 bug fixed by zy END
                    }
                // 2024/02/08 118 bug fixed by zy BEGIN
                    for (Case updCs : updCases) {
                        dlvCaseStatusMap.put(updCs.id,chgCase.status);
                    }
                    // 2024/02/08 118 bug fixed by zy END
                }
            }
           	// データ更新
            if (!updCases.isEmpty()) {
                system.debug('updCases::' + updCases);
                //CRM_Trigger.stopTranTrigger();
                try{
                    update updCases;
                }Catch(Exception e) {
                    news[0].addError(Label.ACROSS_MSG_095 + e.getMessage());
                }
                
                //CRM_Trigger.begTranTrigger();
            }
        }
    }
    /**
     * ケース同期
     * updCases 同期リスト
     * chkCase 変更元ケース
     * chgCase 変更先ケース
     **/
    private void setCloneCase(List<Case> updCases,Case chkCase,Case chgCase){
        // system.debug('hadSyncSet::'  + hadSyncSet);
        // system.debug('chkCase.id::'  + chkCase.id);
        // system.debug('chgCase.id::'  + chgCase.id);
        // 重複更新チェック
        // 2024/01/18 074 bug fixed by zy BEGIN
        if (!hadSyncSet.contains(chkCase.id) && chkCase.id != chgCase.id) {
        // 2024/01/18 074 bug fixed by zy END
            // 変更項目をコピーする
            Case cloneCase = chgCase.clone(false,false);
            system.debug('cloneCase::' + cloneCase);
            // 変更先のIDを設定する
            cloneCase.id = chkCase.id;
            // 同期リストを追加する
            updCases.add(cloneCase);
            // 2024/01/18 074 bug fixed by zy BEGIN
            hadSyncSet.add(cloneCase.id);
            // 2024/01/18 074 bug fixed by zy END
        }
    }
     /**
     * 新規後に共通機能
     * news 変更後のケースリスト
     **/
    private void afterInsCommonSync(List<Case> news,Map<Id,Case> oldMap){
        Map<String,CaseTeamMember> caseteamMemberMap = new Map<String,CaseTeamMember>();
        system.debug('parCaseSet:::' + parCaseSet);
        // 分納フラグを自動設定する
        if (!parCaseSet.isEmpty()) {
            List<Case> caseLst = new List<Case>();
            // 分納親リクエストの分納フラグを設定する
            for (Case cs : [select id,ACROSS_PART_DLV_FLG__c from case where id = :parCaseSet and ACROSS_PART_DLV_FLG__c = false]){
                cs.ACROSS_PART_DLV_FLG__c = true;
                caseLst.add(cs);
            }
            if (!caseLst.isEmpty()) {
                CRM_Trigger.stopTranTrigger();
                update caseLst;
                CRM_Trigger.begTranTrigger();
            }
            
        }
        // 2024/01/31 100 bug fixed by zy BEGIN
        /*
        // ケースチームメンバーを設定する
        List<Case> memberUpdateCases = new List<Case>();
        for (Case cs : news) {
            Case old = null;
            if (oldMap != null) {
                old = oldMap.get(cs.id);
            }
            system.debug('cs:::' + cs);
            if ((old == null && 
                    (!CRM_CommonUtils.isBlank(cs.ACROSS_MK_PIC_USRID_LIST__c ) 
                    || !CRM_CommonUtils.isBlank(cs.ACROSS_EI_PIC_USRID_LIST__c )))
                || (old != null &&(cs.ACROSS_MK_PIC_USRID_LIST__c != old.ACROSS_MK_PIC_USRID_LIST__c
                    || cs.ACROSS_EI_PIC_USRID_LIST__c != old.ACROSS_EI_PIC_USRID_LIST__c))) {
                memberUpdateCases.add(cs);
            }
        }
        if (!memberUpdateCases.isEmpty()) {
            ACR_TeamMemberHelper.refreshTeamMemberByCases(memberUpdateCases);
        }
        */
        // 2024/01/31 100 bug fixed by zy END
        // 新規かつ変更後にケースチームテンプレートを設定する
        // 2024/01/28 bug fixed by zy BEGIN
        afterShare(news,null);
        // 2024/01/28 bug fixed by zy END
        // 事業部ユーザケース共有
        caseShareToBU(news,null);
    }
    // 2023/10/25 分納同期　by zy END
    /**
     * 分納リクエスト対応
     * parCases：分納リクエスト集合
     * parentSeqMap：リクエスト情報集合
     **/
    private void partDLVRequestProcess(Map<String, List<Case>> parCases,Map<String,Case> parentSeqMap){
      // 分納リクエスト対応
      if (!parCases.isEmpty()) {
          // 分納の親リクエストと最大SEQの集合
          Map<String,Integer> parentMap = new Map<String,Integer>();
          // 各親リクエストの最大SEQ数を取得する
          for (AggregateResult res : [select parentId par,max(ACROSS_PART_SEQ__c) maxSeq from case where parentId != null group by parentId]){
              // ユーザーId
              String parentId = CRM_CommonUtils.nullToBlank(res.get('par'));
              // 最大SEQ数
              Integer maxSeq = CRM_CommonUtils.nullToIntZero(res.get('maxSeq'));
              if (!parentMap.containsKey(parentId)) {
                  parentMap.put(parentId,maxSeq);
              }
          }
          // 分納リクエスト情報を設定する
          for (String parId : parCases.keySet()) {
              // 当該親リクエストの最大SEQ数を取得する
              Integer startIdx = parentMap.containsKey(parId) ? parentMap.get(parId) : 1;
              // 当該リクエストの分納リスト
              for (Case ca : parCases.get(parId)){
                  // 当該リクエストの分納リスト
                  if (parentSeqMap.containskey(parId)) {
                      // 分納リクエスト番号は親リクエスト番号に設定する
                      ca.ACROSS_REQ_ID__c = parentSeqMap.get(parId).ACROSS_REQ_ID__c;
                  }
                  system.debug('ca.ACROSS_PART_SEQ__c:::' + ca.ACROSS_PART_SEQ__c);
                  // 分納番号設定なしの場合
                  if (ca.ACROSS_PART_SEQ__c == null) {
                      // 当該親リクエストの最大SEQ数+1
                      startIdx++;
                      // 分納番号を設定する
                      ca.ACROSS_PART_SEQ__c = startIdx;
                      system.debug('startIdx:::' + startIdx);
                  }
              }
          }
      }
    }
    /**
     * リクエストコピー処理
     * copyParCaseMap：コピーリクエスト集合
     * parentSeqMap：リクエスト情報集合
     **/
    private void copyCaseProcess(Map<String,List<Case>> copyParCaseMap, Map<String,Case> parentSeqMap){
        if (!copyParCaseMap.isEmpty()) {
            // コピー情報を対応する
            for (String caseId : copyParCaseMap.keySet()) {
                // コピー先のリクエストを取得する
                if (parentSeqMap.containskey(caseId)) {
                    // 営業（担当者以外）非開示のフラグ
                    boolean openFlg = parentSeqMap.get(caseId).ACROSS_ADMG_OPEN__c;
                    // コピーリクエストの情報を設定する
                    for (Case ca : copyParCaseMap.get(caseId)) {
                        // 営業（担当者以外）非開示を設定する
                        ca.ACROSS_ADMG_OPEN__c = openFlg;
                        // ca.ACROSS_MK_PIC_USRID_LIST__c = parentSeqMap.get(caseId).ACROSS_MK_PIC_USRID_LIST__c;
                        // 営業担当者USERIDリストを設定する
                        if (!CRM_CommonUtils.isBlank(parentSeqMap.get(caseId).ACROSS_EI_PIC_USRID_LIST__c)) {
                            if (CRM_CommonUtils.isBlank(ca.ACROSS_EI_PIC_USRID_LIST__c)) {
                              ca.ACROSS_EI_PIC_USRID_LIST__c = parentSeqMap.get(caseId).ACROSS_EI_PIC_USRID_LIST__c;
                            } else {
                                // 2023/12/27 重複メンバー対応  by zy BEGIN;
                                // ca.ACROSS_EI_PIC_USRID_LIST__c += ';' + parentSeqMap.get(caseId).ACROSS_EI_PIC_USRID_LIST__c;
                                ca.ACROSS_EI_PIC_USRID_LIST__c = mergeContent(ca.ACROSS_EI_PIC_USRID_LIST__c,parentSeqMap.get(caseId).ACROSS_EI_PIC_USRID_LIST__c,';');
                                // 2023/12/27 重複メンバー対応  by zy END;
                            }
                        }
                        system.debug('ca.ACROSS_EI_PIC_USRID_LIST__c:::' + ca.ACROSS_EI_PIC_USRID_LIST__c);
                        // ca.ACROSS_MK_PIC_USR_NAME__c = parentSeqMap.get(caseId).ACROSS_MK_PIC_USR_NAME__c;
                        // 営業担当者を設定する
                        if (!CRM_CommonUtils.isBlank(parentSeqMap.get(caseId).ACROSS_EI_PIC_USR_NAME__c)) {
                            if (CRM_CommonUtils.isBlank(ca.ACROSS_EI_PIC_USR_NAME__c)) {
                              ca.ACROSS_EI_PIC_USR_NAME__c = parentSeqMap.get(caseId).ACROSS_EI_PIC_USR_NAME__c;
                            } else {
                            // 2023/12/27 重複メンバー対応  by zy BEGIN;
                                // ca.ACROSS_EI_PIC_USR_NAME__c += ', ' + parentSeqMap.get(caseId).ACROSS_EI_PIC_USR_NAME__c;
                                ca.ACROSS_EI_PIC_USR_NAME__c = mergeContent(ca.ACROSS_EI_PIC_USR_NAME__c,parentSeqMap.get(caseId).ACROSS_EI_PIC_USR_NAME__c,', ');
                                // 2023/12/27 重複メンバー対応  by zy END;
                                
                            }
                        }
                        // 2023/10/24 bug fixed by zy BEGIN
                        // MK担当者USERIDリストを設定する
                        if (!CRM_CommonUtils.isBlank(parentSeqMap.get(caseId).ACROSS_MK_PIC_USRID_LIST__c)) {
                            if (CRM_CommonUtils.isBlank(ca.ACROSS_MK_PIC_USRID_LIST__c)) {
                                ca.ACROSS_MK_PIC_USRID_LIST__c = parentSeqMap.get(caseId).ACROSS_MK_PIC_USRID_LIST__c;
                            } else {
                                // 2023/12/27 重複メンバー対応  by zy BEGIN;
                                // ca.ACROSS_MK_PIC_USRID_LIST__c += ';' + parentSeqMap.get(caseId).ACROSS_MK_PIC_USRID_LIST__c;
                                ca.ACROSS_MK_PIC_USRID_LIST__c = mergeContent(ca.ACROSS_MK_PIC_USRID_LIST__c,parentSeqMap.get(caseId).ACROSS_MK_PIC_USRID_LIST__c,';');
                                // 2023/12/27 重複メンバー対応  by zy END;
                            }
                        }
                        // MK担当者を設定する
                        if (!CRM_CommonUtils.isBlank(parentSeqMap.get(caseId).ACROSS_MK_PIC_USR_NAME__c)) {
                            if (CRM_CommonUtils.isBlank(ca.ACROSS_MK_PIC_USR_NAME__c)) {
                                ca.ACROSS_MK_PIC_USR_NAME__c = parentSeqMap.get(caseId).ACROSS_MK_PIC_USR_NAME__c;
                            } else {
                                // 2023/12/27 重複メンバー対応  by zy BEGIN;
                                // ca.ACROSS_MK_PIC_USR_NAME__c += ', ' + parentSeqMap.get(caseId).ACROSS_MK_PIC_USR_NAME__c;
                                ca.ACROSS_MK_PIC_USR_NAME__c = mergeContent(ca.ACROSS_MK_PIC_USR_NAME__c,parentSeqMap.get(caseId).ACROSS_MK_PIC_USR_NAME__c,', ');
                                // 2023/12/27 重複メンバー対応  by zy END;
                              
                            }
                        }
                        // 2023/10/24 bug fixed by zy END
                    }
                }
            }
        }
    }
    // 2023/12/27 重複メンバー対応  by zy BEGIN
    private String mergeContent(String beforeContent,String afterContent,String linkStr){
        String result = '';
        Set<String> befSet = new Set<String>(CRM_CommonUtils.nullToBlank(beforeContent).split(linkStr));
        Set<String> aftSet = new Set<String>(CRM_CommonUtils.nullToBlank(afterContent).split(linkStr));
        befSet.addAll(aftSet);
        befSet.remove('');
        if (!befSet.isEmpty()) {
            result = String.join(new List<String>(befSet),linkStr);
        }
        return result;
    }
    // 2024/01/16 058 bug fixed by zy BEGIN
    private void insertTempDeleteCase(){
        system.debug('tempDeleteCase::'  + tempDeleteCase);
        if (!tempDeleteCase.isEmpty()) {
            CRM_Trigger.stopTranTrigger();
            insert tempDeleteCase;
            CRM_Trigger.begTranTrigger();
        }
    }
    // 2024/01/16 058 bug fixed by zy END

    /**
     * 原価ｾﾝﾀ/元指図、サンプル指図自動設定
     * ACROSSエンハンス No25、26_リクエストでの製品名変更時のリクエスト（製品マスタ）連携と自動メール配信 2024/11/20 added by qiaoxin
     **/
    private void autoSetOPPPTYNO(List<Case> prodCaseList,Set<Id> proIds,Boolean isNew){

        Map<Id,ProductMaster__c> productMap = new Map<Id,ProductMaster__c>([
            SELECT Id,ACROSS_HIN_CTG__c,ACROSS_OPPTY_NO__c,ACROSS_SMPL_OPPTY_NO__c 
            FROM ProductMaster__c 
            WHERE Id =: proIds
        ]);

        if(isNew){
            for(Case ca : prodCaseList){
                if(CRM_CommonUtils.isBlank(ca.ACROSS_OPPPTY_NO__c)){
                    ca.ACROSS_OPPPTY_NO__c = productMap.get(ca.ACROSS_HIN_NAME__c).ACROSS_OPPTY_NO__c;
                }
                if(CRM_CommonUtils.isBlank(ca.ACROSS_SMPL_OPPTY_NO__c)){
                    ca.ACROSS_SMPL_OPPTY_NO__c = productMap.get(ca.ACROSS_HIN_NAME__c).ACROSS_SMPL_OPPTY_NO__c;
                }
            }
        }else{
            if(proIds != null){
                for(Case ca : prodCaseList){
                    if(productMap.get(ca.ACROSS_HIN_NAME__c) != null){
                        ca.ACROSS_OPPPTY_NO__c = productMap.get(ca.ACROSS_HIN_NAME__c).ACROSS_OPPTY_NO__c;
                        ca.ACROSS_SMPL_OPPTY_NO__c = productMap.get(ca.ACROSS_HIN_NAME__c).ACROSS_SMPL_OPPTY_NO__c;
                    }
                }
            }else{
                for(Case ca : prodCaseList){
                    ca.ACROSS_OPPPTY_NO__c = null;
                    ca.ACROSS_SMPL_OPPTY_NO__c = null;
                }
            }
        }
    }

// マスタ統合 Add by lixiang start    
    /**
     * ACROSSケースに関連する製品の自動紐付け処理
     *
     * ・Case.製品名（ProductMaster__c 参照）が変更された場合のみ処理対象
     * ・参照元の ProductMaster__c の Name をキーとして
     *   製品コード が NULL の ProductMaster__c（CS用製品）を検索、Product（SFA用商品）を検索
     * ・該当する製品を Case.ProductMasterCS__c と Case.ProductSFA__cに設定する
     *
     * @param newCases   トリガーの new レコードリスト
     * @param oldCaseMap トリガーの oldMap（Insert 時は null）
     */
    public static void autoLinkProducts(List<Case> newCases, Map<Id, Case> oldCaseMap) {

        // ▼ 製品名 が新規または変更された Case のみを格納
        List<Case> changedCases = new List<Case>();
        
        for (Case c : newCases) {
            // 新規作成時（oldMap が null）の場合は全件対象
            if (oldCaseMap == null) {
                changedCases.add(c);
            } 
            else {
                Case oldCase = oldCaseMap.get(c.Id);
                // 製品名 が変更された場合のみ対象とする
                if (oldCase.ACROSS_HIN_NAME__c != c.ACROSS_HIN_NAME__c) {
                    changedCases.add(c);
                }
            }
        }

        // 対象データが存在しない場合は処理終了
        if (changedCases.isEmpty()) {
            return;
        }

        // ▼ Case に設定された 製品マスタ の Id を収集
        Set<Id> productMasterIds = new Set<Id>();
        for (Case c : changedCases) {
            if (c.ACROSS_HIN_NAME__c != null) {
                productMasterIds.add(c.ACROSS_HIN_NAME__c);
            }
        }

        // ▼ 製品マスタ(Id → Name) のマップ
        Map<Id, String> pmIdToName = new Map<Id, String>();
        if (!productMasterIds.isEmpty()) {
            List<ProductMaster__c> sourcePMs = [
                SELECT Id, Name 
                FROM ProductMaster__c 
                WHERE Id IN :productMasterIds
            ];
            for (ProductMaster__c pm : sourcePMs) {
                pmIdToName.put(pm.Id, pm.Name);
            }
        }

        // ▼ 対象となる製品名（Name）を重複なしで収集
        Set<String> targetNames = new Set<String>();
        for (String name : pmIdToName.values()) {
            if (name != null) {
                targetNames.add(name);
            }
        }

        // ▼ Name をキーに、CS用 製品マスタ（製品コード = NULL）を取得
        Map<String, Id> nameToTargetPMId = new Map<String, Id>();
        // ▼ Name をキーに、SFA用 商品を取得
        Map<String, Id> nameToTargetP2Id = new Map<String, Id>();
        if (!targetNames.isEmpty()) {
            // 製品マスタ情報を取得
            List<ProductMaster__c> targetPMs = [
                SELECT Id, Name 
                FROM ProductMaster__c 
                WHERE Name IN :targetNames 
                  AND ACROSS_HIN_CD__c = null
            ];
            for (ProductMaster__c pm : targetPMs) {
                nameToTargetPMId.put(pm.Name, pm.Id);
            }
            // 商品情報を取得
            List<Product2> targetP2s = [
                SELECT Id, Name 
                FROM Product2
                WHERE Name IN :targetNames 
            ];
            for (Product2 p2 : targetP2s) {
                nameToTargetP2Id.put(p2.Name, p2.Id);
            }
        }

        // ▼ Case に CS用製品マスタとSFA用商品 を設定
        for (Case c : changedCases) {
            // 製品名 が未設定の場合は紐付けをクリア
            if (c.ACROSS_HIN_NAME__c == null) {
                c.ProductMasterCS__c = null;
                c.ProductSFA__c = null;
            } else {
                // 参照元 製品マスタ の Name を取得
                String targetName = pmIdToName.get(c.ACROSS_HIN_NAME__c);
                // Name をキーに CS用 製品マスタ を紐付け
                c.ProductMasterCS__c = nameToTargetPMId.get(targetName);
                // Name をキーに SFA用 商品 を紐付け
                c.ProductSFA__c = nameToTargetP2Id.get(targetName);
            }
        }
    }
// マスタ統合 Add by lixiang end

// SFA-ACROSS連携 Add by lixiang start
    // Case の顧客（Account）と顧客審査情報（EXACTS）を双方向に同期する。
    public static void syncAccountAndExacts(List<Case> newList, Map<Id, Case> oldMap) {

        // 各 Case に関連する Account／EXACTS の ID を重複なく収集する。
        Set<Id> accountIds = new Set<Id>();
        Set<Id> exactsIds = new Set<Id>();
        // Account を基準に EXACTS を同期する対象を顧客区分別に保持する。
        // Account → EXACTS
        List<Case> finalFromAccountCases = new List<Case>();
        List<Case> salesFromAccountCases = new List<Case>();
        List<Case> routeFromAccountCases = new List<Case>();
        // EXACTS を基準に Account を逆引きする対象を顧客区分別に保持する。
        // EXACTS → Account
        List<Case> finalFromExactsCases = new List<Case>();
        List<Case> salesFromExactsCases = new List<Case>();
        List<Case> routeFromExactsCases = new List<Case>();
        // 両 Lookup が変更された場合に整合性を確認する対象を保持する。
        // 整合性チェック
        List<Case> finalCheckCases = new List<Case>();
        List<Case> salesCheckCases = new List<Case>();
        List<Case> routeCheckCases = new List<Case>();
        // 最終顧客・販売先顧客・経由顧客のの EXACTS のみクリアされた Case を保持する。
        List<Case> finalClearExactsCases = new List<Case>();
        List<Case> salesClearExactsCases = new List<Case>();
        List<Case> routeClearExactsCases = new List<Case>();

        // =====================================================
        // 1. Case の変更内容を判定
        // =====================================================
        // 複数 Case を一括処理し、変更内容に応じて後続の処理先を振り分ける。
        for (Case c : newList) {
            // 更新時は変更前の Case を取得し、新規時は null として扱う。
            Case oldCase = null;
            if (oldMap != null) {
                oldCase = oldMap.get(c.Id);
            }
            // 現在の顧客区分について、Account／EXACTS の変更有無を判定する。
            Boolean accountChanged = false;
            Boolean exactsChanged = false;
            // -------------------------------------------------
            // 最終顧客
            // -------------------------------------------------
            // 新規時は値の有無、更新時は変更前後の値を比較する。
            if (oldCase == null) {
                accountChanged = c.ACROSS_FinalAccount__c != null;
                exactsChanged = c.ACROSS_FINAL_EXACTSID__c != null;
            } else {
                accountChanged = c.ACROSS_FinalAccount__c != oldCase.ACROSS_FinalAccount__c;
                exactsChanged = c.ACROSS_FINAL_EXACTSID__c != oldCase.ACROSS_FINAL_EXACTSID__c;
            }
            // 両方変更された場合は、入力状態に応じて整合性確認または片方向同期を選択する。
            if (accountChanged && exactsChanged) {
                if (c.ACROSS_FinalAccount__c != null &&
                    c.ACROSS_FINAL_EXACTSID__c != null) {
                    // 両方指定：整合性チェック
                    accountIds.add(c.ACROSS_FinalAccount__c);
                    finalCheckCases.add(c);
                } else if (c.ACROSS_FinalAccount__c != null) {
                    // 顧客名称!= null, 顧客審査番号 = null
                    accountIds.add(c.ACROSS_FinalAccount__c);
                    finalFromAccountCases.add(c);
                } else if (c.ACROSS_FINAL_EXACTSID__c != null) {
                    // 顧客名称 = null, 顧客審査番号 != null
                    exactsIds.add(c.ACROSS_FINAL_EXACTSID__c);
                    finalFromExactsCases.add(c);
                }
            // Account のみ変更された場合、クリア時は EXACTS もクリアし、それ以外は同期対象とする。
            } else if (accountChanged) {
                if (c.ACROSS_FinalAccount__c == null) {
                    // 顧客審査番号をクリア
                    c.ACROSS_FINAL_EXACTSID__c = null;
                } else {
                    accountIds.add(c.ACROSS_FinalAccount__c);
                    // 顧客審査番号同期
                    finalFromAccountCases.add(c);
                }
            // EXACTS のみ変更された場合、クリア時は Account もクリアし、それ以外は逆引き対象とする。
            } else if (exactsChanged) {
                if (c.ACROSS_FINAL_EXACTSID__c == null) {
                    // Account 側の EXACTS を確認するため、同期対象として保持する。
                    if (c.ACROSS_FinalAccount__c != null) {
                        accountIds.add(c.ACROSS_FinalAccount__c);
                        finalClearExactsCases.add(c);
                    }
                } else {
                    // EXACTS のみ変更：対応する Account に変更
                    exactsIds.add(c.ACROSS_FINAL_EXACTSID__c);
                    // 顧客名称同期
                    finalFromExactsCases.add(c);
                }
            // どちらの Lookup も変更されていない場合でも、Account 側の最新 EXACTS を反映する。
            } else if (c.ACROSS_FinalAccount__c != null) {
                // Case の Lookup が未変更でも、
                // Account の最新 EXACTS を同期する
                accountIds.add(c.ACROSS_FinalAccount__c);
                // 顧客審査番号同期
                finalFromAccountCases.add(c);
            }
            // -------------------------------------------------
            // 販売先顧客
            // -------------------------------------------------
            // 販売先顧客の変更判定用フラグを初期化する。
            accountChanged = false;
            exactsChanged = false;
            // 販売先顧客について、新規／更新の違いに応じて変更有無を判定する。
            if (oldCase == null) {
                accountChanged = c.ACROSS_SalesAccount__c != null;
                exactsChanged = c.ACROSS_SALES_EXACTSID__c != null;
            } else {
                accountChanged = c.ACROSS_SalesAccount__c != oldCase.ACROSS_SalesAccount__c;
                exactsChanged = c.ACROSS_SALES_EXACTSID__c != oldCase.ACROSS_SALES_EXACTSID__c;
            }
            // 販売先顧客の両項目が変更された場合は、値の有無で処理先を振り分ける。
            if (accountChanged && exactsChanged) {
                if (c.ACROSS_SalesAccount__c != null && c.ACROSS_SALES_EXACTSID__c != null) {
                    accountIds.add(c.ACROSS_SalesAccount__c);
                    salesCheckCases.add(c);
                } else if (c.ACROSS_SalesAccount__c != null) {
                    accountIds.add(c.ACROSS_SalesAccount__c);
                    salesFromAccountCases.add(c);
                } else if (c.ACROSS_SALES_EXACTSID__c != null) {
                    exactsIds.add(c.ACROSS_SALES_EXACTSID__c);
                    salesFromExactsCases.add(c);
                }
            // 販売先 Account のみ変更された場合は、対応する EXACTS を更新またはクリアする。
            } else if (accountChanged) {
                if (c.ACROSS_SalesAccount__c == null) {
                    c.ACROSS_SALES_EXACTSID__c = null;
                } else {
                    accountIds.add(c.ACROSS_SalesAccount__c);
                    salesFromAccountCases.add(c);
                }
            // 販売先 EXACTS のみ変更された場合は、対応する Account を逆引きまたはクリアする。
            } else if (exactsChanged) {
                if (c.ACROSS_SALES_EXACTSID__c == null) {
                    // Account 側の EXACTS を確認するため、同期対象として保持する。
                    if (c.ACROSS_SalesAccount__c != null) {
                        accountIds.add(c.ACROSS_SalesAccount__c);
                        salesClearExactsCases.add(c);
                    }
                } else {
                    // EXACTS のみ変更：対応する Account に変更
                    exactsIds.add(c.ACROSS_SALES_EXACTSID__c);
                    salesFromExactsCases.add(c);
                }
            // 販売先 Lookup が未変更の場合も、Account 側の EXACTS を再同期する。
            } else if (c.ACROSS_SalesAccount__c != null) {
                // Account の最新 EXACTS を同期
                accountIds.add(c.ACROSS_SalesAccount__c);
                salesFromAccountCases.add(c);
            }
            // -------------------------------------------------
            // 経由顧客
            // -------------------------------------------------
            // 経由顧客の変更判定用フラグを初期化する。
            accountChanged = false;
            exactsChanged = false;
            // 経由顧客について、新規／更新の違いに応じて変更有無を判定する。
            if (oldCase == null) {
                accountChanged = c.ACROSS_RouteAccount__c != null;
                exactsChanged = c.ACROSS_ROTE_EXACTSID__c != null;
            } else {
                accountChanged = c.ACROSS_RouteAccount__c != oldCase.ACROSS_RouteAccount__c;
                exactsChanged = c.ACROSS_ROTE_EXACTSID__c != oldCase.ACROSS_ROTE_EXACTSID__c;
            }
            // 経由顧客の両項目が変更された場合は、値の有無で処理先を振り分ける。
            if (accountChanged && exactsChanged) {
                if (c.ACROSS_RouteAccount__c != null && c.ACROSS_ROTE_EXACTSID__c != null) {
                    accountIds.add(c.ACROSS_RouteAccount__c);
                    routeCheckCases.add(c);
                } else if (c.ACROSS_RouteAccount__c != null) {
                    accountIds.add(c.ACROSS_RouteAccount__c);
                    routeFromAccountCases.add(c);
                } else if (c.ACROSS_ROTE_EXACTSID__c != null) {
                    exactsIds.add(c.ACROSS_ROTE_EXACTSID__c);
                    routeFromExactsCases.add(c);
                }
            // 経由 Account のみ変更された場合は、対応する EXACTS を更新またはクリアする。
            } else if (accountChanged) {
                if (c.ACROSS_RouteAccount__c == null) {
                    c.ACROSS_ROTE_EXACTSID__c = null;
                } else {
                    accountIds.add(c.ACROSS_RouteAccount__c);
                    routeFromAccountCases.add(c);
                }
            // 経由 EXACTS のみ変更された場合は、対応する Account を逆引きまたはクリアする。
            } else if (exactsChanged) {
                if (c.ACROSS_ROTE_EXACTSID__c == null) {
                    // Account 側の EXACTS を確認するため、同期対象として保持する。
                    if (c.ACROSS_RouteAccount__c != null) {
                        accountIds.add(c.ACROSS_RouteAccount__c);
                        routeClearExactsCases.add(c);
                    }
                } else {
                    // EXACTS のみ変更：対応する Account に変更
                    exactsIds.add(c.ACROSS_ROTE_EXACTSID__c);
                    routeFromExactsCases.add(c);
                }
            // 経由 Lookup が未変更の場合も、Account 側の EXACTS を再同期する。
            } else if (c.ACROSS_RouteAccount__c != null) {
                // Account の最新 EXACTS を同期
                accountIds.add(c.ACROSS_RouteAccount__c);
                routeFromAccountCases.add(c);
            }
        }

        // =====================================================
        // 2. Account を一括取得
        // Account は Id で取得し、関連 EXACTS の公開区分・組織は後続で判定
        // =====================================================
        // 収集した Account ID をキーに、関連 EXACTS の公開区分と組織を含めて一括取得する。
        Map<Id, Account> accountMap = new Map<Id, Account>();
        if (!accountIds.isEmpty()) {
            accountMap = new Map<Id, Account>([
                SELECT Id, EXACTSID__c,EXACTSID__r.Name,
                    EXACTSID__r.OPEN_FLG__c, EXACTSID__r.EXA_RES_ORG__c
                FROM Account
                WHERE Id IN :accountIds
            ]);
        }

        // 最終顧客：EXACTS のみクリアされた場合、Account 側の EXACTS 設定有無を確認する。
        for (Case clearCase : finalClearExactsCases) {
            Account acc = accountMap.get(clearCase.ACROSS_FinalAccount__c);
            if (acc != null && acc.EXACTSID__c != null) {
                clearCase.ACROSS_FinalAccount__c = null;
            }
        }

        // 販売先顧客：EXACTS のみクリアされた場合、Account 側の EXACTS 設定有無を確認する。
        for (Case clearCase : salesClearExactsCases) {
            Account acc = accountMap.get(clearCase.ACROSS_SalesAccount__c);
            if (acc != null && acc.EXACTSID__c != null) {
                clearCase.ACROSS_SalesAccount__c = null;
            }
        }

        // 経由顧客：EXACTS のみクリアされた場合、Account 側の EXACTS 設定有無を確認する。
        for (Case clearCase : routeClearExactsCases) {
            Account acc = accountMap.get(clearCase.ACROSS_RouteAccount__c);
            if (acc != null && acc.EXACTSID__c != null) {
                clearCase.ACROSS_RouteAccount__c = null;
            }
        }

        // =====================================================
        // 3. Account → EXACTS
        // 公開・SSS の最新 EXACTS を設定。対象外・未関連の場合は Case の EXACTS をクリア
        // =====================================================
        // 最終顧客の Account を取得し、参照できない場合は Case の EXACTS のみクリアする。
        // 最終顧客
        for (Case c : finalFromAccountCases) {
            Account acc = accountMap.get(c.ACROSS_FinalAccount__c);
            if (acc == null) {
                c.ACROSS_FINAL_EXACTSID__c = null;
                continue;
            }
            // 「公開」かつ「SSS」、審査番号が A または B で始まる場合のみ同期
            if (acc.EXACTSID__c != null &&
                acc.EXACTSID__r != null &&
                acc.EXACTSID__r.OPEN_FLG__c == '公開' &&
                acc.EXACTSID__r.EXA_RES_ORG__c == 'SSS' &&
                !String.isBlank(acc.EXACTSID__r.Name) &&
                (acc.EXACTSID__r.Name.toUpperCase().startsWith('A') || acc.EXACTSID__r.Name.toUpperCase().startsWith('B'))) {
                
                c.ACROSS_FINAL_EXACTSID__c = acc.EXACTSID__c;
            } else {
                // Account は保持し、Case の EXACTS のみクリア
                c.ACROSS_FINAL_EXACTSID__c = null;
            }
        }

        // 販売先顧客
        for (Case c : salesFromAccountCases) {
            Account acc = accountMap.get(c.ACROSS_SalesAccount__c);
            if (acc == null) {
                c.ACROSS_SALES_EXACTSID__c = null;
                continue;
            }
            // 「公開」かつ「SSS」、審査番号が A または B で始まる場合のみ同期
            if (acc.EXACTSID__c != null &&
                acc.EXACTSID__r != null &&
                acc.EXACTSID__r.OPEN_FLG__c == '公開' &&
                acc.EXACTSID__r.EXA_RES_ORG__c == 'SSS' &&
                !String.isBlank(acc.EXACTSID__r.Name) &&
                (acc.EXACTSID__r.Name.toUpperCase().startsWith('A') || acc.EXACTSID__r.Name.toUpperCase().startsWith('B'))) {

                c.ACROSS_SALES_EXACTSID__c = acc.EXACTSID__c;
            } else {
                // Account は保持し、Case の EXACTS のみクリア
                c.ACROSS_SALES_EXACTSID__c = null;
            }
        }

        // 経由顧客
        for (Case c : routeFromAccountCases) {
            Account acc = accountMap.get(c.ACROSS_RouteAccount__c);
            if (acc == null) {
                c.ACROSS_ROTE_EXACTSID__c = null;
                continue;
            }
            // 「公開」かつ「SSS」、審査番号が A または B で始まる場合のみ同期
            if (acc.EXACTSID__c != null &&
                acc.EXACTSID__r != null &&
                acc.EXACTSID__r.OPEN_FLG__c == '公開' &&
                acc.EXACTSID__r.EXA_RES_ORG__c == 'SSS' &&
                !String.isBlank(acc.EXACTSID__r.Name) && 
                (acc.EXACTSID__r.Name.toUpperCase().startsWith('A') || acc.EXACTSID__r.Name.toUpperCase().startsWith('B'))) {

                c.ACROSS_ROTE_EXACTSID__c = acc.EXACTSID__c;
            } else {
                // Account は保持し、Case の EXACTS のみクリア
                c.ACROSS_ROTE_EXACTSID__c = null;
            }
        }

        // =====================================================
        // 4. Account / EXACTS 整合性チェック（両方指定時、不一致はエラー）
        // Account と EXACTS の両方を明示的に指定・変更した場合
        // =====================================================
        // 最終顧客の両 Lookup が変更された場合に、Account と EXACTS の対応関係を確認する。
        // 最終顧客
        for (Case c : finalCheckCases) {
            Account acc = accountMap.get(c.ACROSS_FinalAccount__c);
            if (acc == null) {
                c.ACROSS_FINAL_EXACTSID__c = null;
                continue;
            }
            // Account が参照する EXACTS と Case 指定値が異なる場合は保存エラーとする。
            if (acc.EXACTSID__c != c.ACROSS_FINAL_EXACTSID__c) {
                c.ACROSS_FINAL_EXACTSID__c.addError(Label.ACR_CaseExactsMismatchMsg);
                continue;
            }
            // 最終顧客：一致していても同期条件を満たさない場合は、メッセージなしで EXACTS をクリア
            if (acc.EXACTSID__c != null &&
                (acc.EXACTSID__r == null || acc.EXACTSID__r.OPEN_FLG__c != '公開' || acc.EXACTSID__r.EXA_RES_ORG__c != 'SSS' || String.isBlank(acc.EXACTSID__r.Name) || 
                    (!acc.EXACTSID__r.Name.toUpperCase().startsWith('A') && !acc.EXACTSID__r.Name.toUpperCase().startsWith('B')))) {
                c.ACROSS_FINAL_EXACTSID__c = null;
                continue;
            }
        }
        // 販売先顧客について、両 Lookup の一致確認と同期対象条件を判定する。
        // 販売先顧客
        for (Case c : salesCheckCases) {
            Account acc = accountMap.get(c.ACROSS_SalesAccount__c);
            if (acc == null) {
                c.ACROSS_SALES_EXACTSID__c = null;
                continue;
            }
            if (acc.EXACTSID__c != c.ACROSS_SALES_EXACTSID__c) {
                c.ACROSS_SALES_EXACTSID__c.addError(Label.ACR_CaseExactsMismatchMsg);
                continue;
            }
            // 販売先顧客：一致していても同期条件を満たさない場合は、メッセージなしで EXACTS をクリア
            if (acc.EXACTSID__c != null &&
                (acc.EXACTSID__r == null || acc.EXACTSID__r.OPEN_FLG__c != '公開' || acc.EXACTSID__r.EXA_RES_ORG__c != 'SSS' || String.isBlank(acc.EXACTSID__r.Name) ||
                    (!acc.EXACTSID__r.Name.toUpperCase().startsWith('A') && !acc.EXACTSID__r.Name.toUpperCase().startsWith('B')))) {
                c.ACROSS_SALES_EXACTSID__c = null;
                continue;
            }
        }
        // 経由顧客について、両 Lookup の一致確認と同期対象条件を判定する。
        // 経由顧客
        for (Case c : routeCheckCases) {
            Account acc = accountMap.get(c.ACROSS_RouteAccount__c);
            if (acc == null) {
                c.ACROSS_ROTE_EXACTSID__c = null;
                continue;
            }
            if (acc.EXACTSID__c != c.ACROSS_ROTE_EXACTSID__c) {
                c.ACROSS_ROTE_EXACTSID__c.addError(Label.ACR_CaseExactsMismatchMsg);
                continue;
            }
            // 経由顧客：一致していても同期条件を満たさない場合は、メッセージなしで EXACTS をクリア
            if (acc.EXACTSID__c != null &&
                (acc.EXACTSID__r == null || acc.EXACTSID__r.OPEN_FLG__c != '公開' || acc.EXACTSID__r.EXA_RES_ORG__c != 'SSS' || String.isBlank(acc.EXACTSID__r.Name) ||
                    (!acc.EXACTSID__r.Name.toUpperCase().startsWith('A') && !acc.EXACTSID__r.Name.toUpperCase().startsWith('B')))) {
                c.ACROSS_ROTE_EXACTSID__c = null;
                continue;
            }
        }

        // =====================================================
        // 5. EXACTS → Account
        // 複数 Account の場合は最初の1件を取得
        // =====================================================
        // EXACTS ID ごとに、対応する Account ID を保持する Map を作成する。
        Map<Id, Id> exactsAccountMap = new Map<Id, Id>();
        // 逆引き対象が存在する場合のみ、除外設定を取得して Account を検索する。
        if (!exactsIds.isEmpty()) {
            Set<String> excludedAccountNames = new Set<String>();
            try {
                // 既存の共通処理から、EXACTS → Account の同期設定を取得する。
                // 既存パーサーで Metadata の取得・JSON 解析を行う
                CRM_SyncIntegrationConfigParser.SyncConfig syncConfig = CRM_SyncIntegrationConfigParser.loadToAccountSyncConfig();
                // 設定が想定するオブジェクト間のマッピングであることを確認する。
                if (syncConfig != null && syncConfig.sourceSObjectApi == 'EXACTS_KOKYAKU__c' &&
                    syncConfig.targetSObjectApi == 'Account' && syncConfig.fieldMappings != null) {
                    // 顧客名から Account 名へのマッピングを探索する。
                    for (CRM_SyncIntegrationConfigParser.FieldMapping mapping : syncConfig.fieldMappings) {
                        if (mapping == null) {
                            continue;
                        }
                        // 該当マッピングに設定された除外顧客名を取得する。
                        if (mapping.sourceField == 'CUST_NAME__c' && mapping.targetField == 'Name') {
                            // 取得できない場合は除外なしとして処理を続行
                            if (mapping.targetExcludeds != null) {
                                for (String excludedName : mapping.targetExcludeds) {
                                    if (excludedName != null) {
                                        excludedAccountNames.add(excludedName);
                                    }
                                }
                            }
                        }
                    }
                }
            // 設定取得や解析に失敗した場合は、除外条件を適用せず処理を継続する。
            } catch (Exception e) {
                // 設定未登録・JSON 解析失敗などの場合は除外なし
                // 途中まで取得した除外値もクリアする
                excludedAccountNames.clear();
            }

            // 公開／SSS、審査番号 A・B 始まりの条件で Account を取得する。
            // 優先対象の Account が存在する場合は、その Account を優先して採用する。
            Map<Id, Id> priorityAccountMap = new Map<Id, Id>();

            for (Account acc : [
                SELECT Id, Name, EXACTSID__c
                FROM Account
                WHERE EXACTSID__c IN :exactsIds
                AND EXACTSID__r.OPEN_FLG__c = '公開'
                AND EXACTSID__r.EXA_RES_ORG__c = 'SSS'
                AND IsDelete__c = False
                AND (EXACTSID__r.Name LIKE 'A%' OR EXACTSID__r.Name LIKE 'B%')
                ORDER BY CreatedDate ASC, Id ASC
            ]) {
                // 同じ EXACTS に紐づく Account のうち、最初の1件を保持する。
                if (!exactsAccountMap.containsKey(acc.EXACTSID__c)) {
                    exactsAccountMap.put(acc.EXACTSID__c, acc.Id);
                }

                // 優先対象の Account が存在する場合は、最初の1件を優先して保持する。
                if (excludedAccountNames.contains(acc.Name) &&
                    !priorityAccountMap.containsKey(acc.EXACTSID__c)) {
                    priorityAccountMap.put(acc.EXACTSID__c, acc.Id);
                }
            }

            // 優先対象の Account が存在する場合は、取得結果を上書きする。
            exactsAccountMap.putAll(priorityAccountMap);
        }
        // 最終顧客の EXACTS に対応する Account を設定し、該当なしの場合は EXACTS をクリアする。
        // 最終顧客
        for (Case c : finalFromExactsCases) {
            Id accountId = exactsAccountMap.get(c.ACROSS_FINAL_EXACTSID__c);
            if (accountId == null) {
                c.ACROSS_FINAL_EXACTSID__c = null;
                continue;
            }
            c.ACROSS_FinalAccount__c = accountId;
        }
        // 販売先顧客の EXACTS に対応する Account を設定し、該当なしの場合は EXACTS をクリアする。
        // 販売先顧客
        for (Case c : salesFromExactsCases) {
            Id accountId = exactsAccountMap.get(c.ACROSS_SALES_EXACTSID__c);
            if (accountId == null) {
                c.ACROSS_SALES_EXACTSID__c = null;
                continue;
            }
            c.ACROSS_SalesAccount__c = accountId;
        }
        // 経由顧客の EXACTS に対応する Account を設定し、該当なしの場合は EXACTS をクリアする。
        // 経由顧客
        for (Case c : routeFromExactsCases) {
            Id accountId = exactsAccountMap.get(c.ACROSS_ROTE_EXACTSID__c);
            if (accountId == null) {
                c.ACROSS_ROTE_EXACTSID__c = null;
                continue;
            }
            c.ACROSS_RouteAccount__c = accountId;
        }
    }
// SFA-ACROSS連携 Add by lixiang end
}