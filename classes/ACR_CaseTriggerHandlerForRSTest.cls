@isTest
private class ACR_CaseTriggerHandlerForRSTest {
    static testMethod void testMethod1() {
        User salesUser = ACR_TestCommon.createAcrossSalesAdminUser('TEST_SALE_USER01','ADMS',null);
        system.debug('isStop::' + CRM_Trigger.tranTriggerIsStop());
        User gtcUser = ACR_TestCommon.createAcrossUser('TEST_BU_USER01','ADMS',null);
        system.debug('isStop::' + CRM_Trigger.tranTriggerIsStop());
        Account acc = CRM_TestCommon.createAccount();
        ACROSS_CUST__c cust = new ACROSS_CUST__c(ACCOUNT__c  = acc.id,CUST_CD__c  = 'test001');
        insert cust;
        ACROSS_CUST__c cust2 = new ACROSS_CUST__c(ACCOUNT__c  = acc.id,CUST_CD__c  = 'test002');
        insert cust2;
        system.debug('isStop::' + CRM_Trigger.tranTriggerIsStop());
        String pmDevName = 'Sample_Request';
        // Id prodId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('ProductMaster__c', pmDevName);
        ProductMaster__c  pm = new ProductMaster__c (name = 'IMX001',ACROSS_HIN_CD__c = 'imx001');
        insert pm;
        system.debug('isStop::' + CRM_Trigger.tranTriggerIsStop());
        String jgCtg = gtcUser.ACROSS_JH_CTG__c.split(';')[0];
        system.runAs(gtcUser){
            // ACR_JGK_BIND__c 
            ACR_TestCommon.createAsgnGroup(jgCtg,pm.id);
        }
        system.debug('isStop::' + CRM_Trigger.tranTriggerIsStop());
        Id currentRecordTypeId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('Case', System.Label.CRM_CASE_RECORDTYPE_DEVNAME_RS);
        Case req = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id,status = ACR_CaseCommBaseCtrl.STATUS_DRAFT);
        insert req;
        system.debug('isStop::' + CRM_Trigger.tranTriggerIsStop());
        Case c = [select id, ACROSS_REQ_ID__c from case where id = :req.id];
        system.debug('c.ACROSS_REQ_ID__c::' + c.ACROSS_REQ_ID__c);
        System.assertEquals(c.ACROSS_REQ_ID__c.substring(0, 7), DateTime.newInstance(2025, 12, 29, 12, 0, 0).forMat('yyMMdd') + '-');
        //顧客名
        // req.ACROSS_CUST_NM__c = cust.id;
        //内外販
        req.ACROSS_INT_EXT_KBN__c = '内販';
        //事業カテゴリ
        req.ACROSS_JG_CTG__c = jgCtg;
        //希望納期
        req.ACROSS_REQ_DELV_DATE__c = system.today().addDays(10);
        //希望数量
        req.ACROSS_REQ_QTY__c = 10;
        //サンプルステータス
        req.ACROSS_SMPL_ST__c = 'TS';
        //有償無償
        //
        update req;
        req.ACROSS_HIN_NAME__c  = pm.id;
        //評価データ有無
        req.ACROSS_SMPL_SPEC_DATA_UMU__c = '有';
        //リクエスト種別
        req.ACROSS_REQ_TYPE__c = '貸出';
        //国内外
        req.ACROSS_AREA_KBN__c = '国内 ';
        //事業部担当者アサイングループ
        // req.ACROSS_ASSIGN_GROUP__c = null;
        //回答・合意数量
        req.ACROSS_QTY__c = 15;
        //回答・合意納期
        req.ACROSS_DELV_DATE__c = system.today().addDays(5);
        //納期合意区分
        req.ACROSS_AGR_KBN__c = true;
        //出荷場所
        req.ACROSS_SHIP_LOC__c = '厚木';
        //出荷数量
        req.ACROSS_SHIP_QTY__c = 10;
        //顧客着予定日
        req.ACROSS_ARRV_DATE__c = system.today().addDays(1);
        //出荷日（貸出日）
        req.ACROSS_SHIP_DATE__c =system.today();
        req.ACROSS_RTN_EXPC_DATE__c = system.today();
        req.ACROSS_FIX_PRIC__c = 555;
        req.ACROSS_CUST_NM__c = cust2.id;
        req.ACROSS_REQ_ID__c = '251228-001';
        update req;
        
        ACR_LightningCompCtrl.center('cloneCaseInfo',req.id);
        // insert new Case(COPY_FROM__c = req.id);
        // delete [select id from case where parentId = :req.id];
        // delete req;
        //req.status = ACR_CaseTriggerHandlerForRS.STATUS_CLOSE;
        req.status = ACR_CaseCommBaseCtrl.STATUS_OPEN;
        update req;
        c = [select id, ACROSS_REQ_ID__c from case where id = :req.id];
        system.debug('c.ACROSS_REQ_ID__c::' + c.ACROSS_REQ_ID__c);
        System.assertEquals(c.ACROSS_REQ_ID__c.substring(0, 7), DateTime.newInstance(2025, 12, 29, 12, 0, 0).forMat('yyMMdd') + '-');

        Test.startTest();
        CommObjFieldChangeHistoryCtrl ctrl1 = new CommObjFieldChangeHistoryCtrl('SampleRequest__c',TriggerOperation.AFTER_INSERT,new List<Case>{req},null,new List<String>{'ACROSS_CUST_NM__c'});
        ctrl1 = new CommObjFieldChangeHistoryCtrl('Object_History__c','SampleRequest__c',TriggerOperation.AFTER_INSERT,new List<Case>{req},null,new List<String>{'ACROSS_CUST_NM__c'});
        ctrl1 = new CommObjFieldChangeHistoryCtrl('Object_History__c','SampleRequest__c',TriggerOperation.AFTER_INSERT,new List<Case>{req},null,'across');
        Test.stopTest();
    }
    static testMethod void testMethod2() {
        ACROSS_CUST__c cust = new ACROSS_CUST__c(CUST_CD__c  = 'test001');
        insert cust;
        Id currentRecordTypeId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('Case', System.Label.CRM_CASE_RECORDTYPE_DEVNAME_RS);
        Case req = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id);
        Test.startTest();
        insert req;
        Test.stopTest();
        delete req;
    }
    static testMethod void testMethod3() {
        ACROSS_CUST__c cust = new ACROSS_CUST__c(CUST_CD__c  = 'test001');
        insert cust;
        Id currentRecordTypeId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('Case', System.Label.CRM_CASE_RECORDTYPE_DEVNAME_RS);
        Case req = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id);
        insert req;
        ContentVersion contentVersion = new ContentVersion(
                                            Title          = 'a picture',
                                            PathOnClient   = 'Pic.jpg',
                                            VersionData    = Blob.valueOf('Test Content'),
                                            IsMajorVersion = true);
        insert contentVersion; 
        contentVersion ver = [select id,contentDocumentId from contentVersion where id = :contentVersion.id];
        if (ver != null) {
            ContentDocumentLink cdl = New ContentDocumentLink();
            cdl.LinkedEntityId = req.id;
            cdl.ContentDocumentId = ver.contentDocumentId;
            cdl.shareType = 'V';
            insert cdl;
            ACR_LightningCompCtrl.center('cloneCaseInfo',req.id);
            ContentDocument cd = new ContentDocument(title='test-001',id = ver.contentDocumentId);   
            update cd;
            delete cdl;
            delete cd;
        }
    }
    static testMethod void testMethod4(){
        String pmDevName = 'Sample_Request';
        String objName = CommConst.OBJECT_ACR_ASGN_GROUP;
        String parName = CommConst.RECORDTYPE_DEV_NAME_ACR_ASGN_GROUP;
        Id parId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName(objName, parName);
        Account acc = CRM_TestCommon.createAccount();
        ACROSS_CUST__c cust = new ACROSS_CUST__c(ACCOUNT__c  = acc.id,CUST_CD__c  = 'test001');
        // Id prodId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('ProductMaster__c', pmDevName);
        insert cust;
        ProductMaster__c  pm = new ProductMaster__c (name = 'IMX001',ACROSS_HIN_CD__c = 'imx001',ACROSS_HIN_CTG__c = 'IMXX');
        CRM_Trigger.stopTranTrigger();
        insert pm;
        CRM_Trigger.begTranTrigger();
        Id currentRecordTypeId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('Case', System.Label.CRM_CASE_RECORDTYPE_DEVNAME_RS);
        // Case req = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id);
        
        User gtcUser = ACR_TestCommon.createAcrossUser('TEST_BU_USER01','ADMS',null);
        String jgCtg = gtcUser.ACROSS_JH_CTG__c.split(';')[0];
        ACROSS_ASGN_GROUP__c asgnGroup = new ACROSS_ASGN_GROUP__c(ACROSS_JG_CTG_G__c = jgCTG,
                                                                      ACROSS_GRP_NAME__c = 'test001' + system.now().format('yyyyMMddHHmmssSSS'),recordtypeId = parId);
        CRM_Trigger.stopTranTrigger();
        insert asgnGroup;
        CRM_Trigger.begTranTrigger();
        String memberName = CommConst.RECORDTYPE_DEV_NAME_ACR_ASGN_GROUPMEMBER;
        Id memberId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName(objName, memberName);
        ACROSS_ASGN_GROUP__c childGroup1 = new ACROSS_ASGN_GROUP__c(ACROSS_PARENT_G__c = asgnGroup.id,
                                                                                        ACROSS_G_USER__c = gtcUser.id,
                                                                                        recordtypeId = memberId,
                                                                                        ACROSS_USER_ROLE__c = 'BPM');
        
        CRM_Trigger.stopTranTrigger();
        insert childGroup1;
        CRM_Trigger.begTranTrigger();
        String groupId = asgnGroup.id;
        Case req = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id,ACROSS_JG_CTG__c = jgCtg,ACROSS_HIN_NAME__c  = pm.id);
        req.ACROSS_Copy2QTY__c = true;
        req.ACROSS_Copy2_SHIP_DATE__c = true;
        req.ACROSS_Copy2_ARRV_DATE__c = true;
        insert req;
        Case req1 = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id, COPY_FROM__c = req.id);
        insert req1;
        system.runAs(gtcUser){
            // 内外販
            req.ACROSS_INT_EXT_KBN__c = '内販';
            //事業カテゴリ
            req.ACROSS_JG_CTG__c = jgCtg;
            //事業部担当者アサイングループ
            req.ACROSS_ASSIGN_GROUP__c = null;
            //希望納期
            req.ACROSS_REQ_DELV_DATE__c = system.today().addDays(10);
            //希望数量
            req.ACROSS_REQ_QTY__c = 10;
            //サンプルステータス
            req.ACROSS_SMPL_ST__c = 'TS';
            //評価データ有無
            req.ACROSS_SMPL_SPEC_DATA_UMU__c = '有';
            //リクエスト種別
            req.ACROSS_REQ_TYPE__c = '貸出';
            //国内外
            req.ACROSS_AREA_KBN__c = '国内 ';
            //回答・合意数量
            req.ACROSS_QTY__c = 15;
            //回答・合意納期
            req.ACROSS_DELV_DATE__c = system.today().addDays(5);
            //納期合意区分
            req.ACROSS_AGR_KBN__c = true;
            //出荷場所
            req.ACROSS_SHIP_LOC__c = '厚木';
            //出荷数量
            req.ACROSS_SHIP_QTY__c = 10;
            //顧客着予定日
            req.ACROSS_ARRV_DATE__c = system.today().addDays(1);
            //出荷日（貸出日）
            req.ACROSS_SHIP_DATE__c =system.today();
            req.ACROSS_RTN_EXPC_DATE__c = system.today();
            req.ACROSS_FIX_PRIC__c = 555;
            //有償無償
            req.ACROSS_CHRG_KBN__c = ACR_CaseCommBaseCtrl.FIELD_CHRG_TYPE_PAID;
            
            // Test.startTest();
            //insert req;
            // Test.stopTest();
            req.status = ACR_CaseCommBaseCtrl.STATUS_OPEN;
            req.ACROSS_Copy2QTY__c = true;
            req.ACROSS_Copy2_SHIP_DATE__c = true;
            req.ACROSS_Copy2_ARRV_DATE__c = true;
            req1.ACROSS_JG_CTG__c = gtcUser.ACROSS_JH_CTG__c.split(';')[1];
            (new ACR_CaseTriggerHandlerForRS()).beforeUpdate(new LIsT<Case>{req},new Map<Id,Case>{req.id => req1});
            (new ACR_CaseTriggerHandlerForRS()).afterUpdate(new LIsT<Case>{req},new Map<Id,Case>{req.id => req1});
            req.ACROSS_SMPL_SPEC_DATA_UMU__c = 'test';
            //事業部担当者アサイングループ
            req.ACROSS_ASSIGN_GROUP__c = groupId;
            req.ACROSS_RTN_DATE__c = system.today();

            ACR_JGK_BIND__c bind = new ACR_JGK_BIND__c(APP_END_DATE__c = system.today().addDays(1),
                                                app_str_date__c = system.today().addDays(-1),
                                                HIN_CTG__c = 'IMXX', JG_Ctg__c = jgCtg);
            insert bind;
            (new ACR_CaseTriggerHandlerForRS()).beforeUpdate(new LIsT<Case>{req},new Map<Id,Case>{req.id => req1});
            // (new ACR_CaseTriggerHandlerForRS()).afterUpdate(new LIsT<Case>{req},new Map<Id,Case>{req.id => req1});
            req.status = ACR_CaseCommBaseCtrl.STATUS_OPEN;
            //req.ACROSS_ASSIGN_GROUP__c = null;
            req.ACROSS_MK_PIC_USRID_LIST__c = 'test';
            req.ACROSS_MK_PIC_USR_NAME__c = 'test';
            (new ACR_CaseTriggerHandlerForRS()).beforeInsert(new LIsT<Case>{req.clone(false,false)});
            // (new ACR_CaseTriggerHandlerForRS()).afterInsert(new LIsT<Case>{req});
            req1.status = ACR_CaseCommBaseCtrl.STATUS_DRAFT;
            // system.debug('groups[0]::' + asgnGroup);
            Map<Id,ACROSS_ASGN_GROUP__c> asgnMap = ACR_CaseCommBaseCtrl.getAsignGroupMap(new Set<String>{asgnGroup.id});
            // update req;
            ACR_CaseCommBaseCtrl.UserRoleByCase roleCase = new ACR_CaseCommBaseCtrl.UserRoleByCase(gtcUser,req,req1,asgnMap.get(asgnGroup.id));
            req.ACROSS_CUST_REM__c = '555';
            //リクエスト種別
            req.ACROSS_REQ_TYPE__c = '無償';
            req.ACROSS_REQ_ID__c = 'test001';
            (new ACR_CaseTriggerHandlerForRS()).beforeUpdate(new LIsT<Case>{req},new Map<Id,Case>{req.id => req1});
            //リクエスト種別
            req.ACROSS_REQ_TYPE__c = '通常';
            (new ACR_CaseTriggerHandlerForRS()).beforeUpdate(new LIsT<Case>{req},new Map<Id,Case>{req.id => req1});
            
            roleCase.filterStatusChange();
            req.status = ACR_CaseCommBaseCtrl.STATUS_DRAFT;
            req1.status = ACR_CaseCommBaseCtrl.STATUS_CANCEL;
            roleCase.filterStatusChange();
            req.status = ACR_CaseCommBaseCtrl.STATUS_DRAFT;
            req1.status = ACR_CaseCommBaseCtrl.STATUS_CANCEL;
            roleCase.filterStatusChange();
        }
        
        Case req3 = new Case(recordTypeId = currentRecordTypeId,ACROSS_CUST_NM__c = cust.id,ACROSS_JG_CTG__c = jgCtg,ACROSS_HIN_NAME__c  = pm.id,parentId = req.id,ACROSS_PART_DLV_FLG__c = true);
        CRM_Trigger.stopTranTrigger();
        insert req3;
        CRM_Trigger.begTranTrigger();
        (new ACR_CaseTriggerHandlerForRS()).beforeInsert(new LIsT<Case>{req3});
        CommDefine__mdt acrossCommDef = CommConst.acrossCommDef;
        String[] fieldArr = CRM_CommonUtils.nullToBlank(acrossCommDef.Partial_SyncFields__c).trim().deleteWhiteSpace().split(';');
        if (!fieldArr.isEmpty()) {
            req3.put(fieldArr[0],null);
        }
        // try{
        //     (new ACR_CaseTriggerHandlerForRS()).afterUpdate(new LIsT<Case>{req3},new Map<Id,Case>{req3.id => req1});
        // }catch(exception e){} 
    }
// SFA-ACROSS連携 Add by lixiang start
    // 顧客審査情報同期用のテストデータを作成する。
    private static EXACTS_KOKYAKU__c createSyncTestExacts(String customerName, String openFlg, String org) {
        EXACTS_KOKYAKU__c exacts = new EXACTS_KOKYAKU__c(CUST_NAME__c = customerName, OPEN_FLG__c = openFlg, EXA_RES_ORG__c = org);
        insert exacts;
        return exacts;
    }

    // 取引先に顧客審査情報を紐づける。
    private static Account createSyncTestAccount(EXACTS_KOKYAKU__c exacts) {
        Account acc = CRM_TestCommon.createAccount();
        acc.EXACTSID__c = exacts.Id;
        update acc;
        return acc;
    }

    // 2件目の取引先は取引先名を変え、重複登録エラーを回避する。
    private static Account createAdditionalSyncTestAccount(Account sourceAcc, EXACTS_KOKYAKU__c exacts) {
        Account acc = sourceAcc.clone(false, true, false, false);
        acc.Name = sourceAcc.Name + '_SYNC_02';
        acc.EXACTSID__c = exacts.Id;
        insert acc;
        return acc;
    }

    // 新規：Account→EXACTS、EXACTS→Account、両方指定、対象外をまとめて確認する。
    @isTest
    static void testSyncAccountAndExactsInsert() {
        EXACTS_KOKYAKU__c e1 = createSyncTestExacts('同期新規顧客1', '公開', 'SSS');
        EXACTS_KOKYAKU__c e2 = createSyncTestExacts('同期新規顧客2', '公開', 'SSS');
        Account a1 = createSyncTestAccount(e1);
        Case fromAccount = new Case(ACROSS_FinalAccount__c = a1.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_RouteAccount__c = a1.Id);
        Case fromExacts = new Case(ACROSS_FINAL_EXACTSID__c = e1.Id, ACROSS_SALES_EXACTSID__c = e1.Id, ACROSS_ROTE_EXACTSID__c = e1.Id);
        Case matched = new Case(ACROSS_FinalAccount__c = a1.Id, ACROSS_FINAL_EXACTSID__c = e1.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_SALES_EXACTSID__c = e1.Id, ACROSS_RouteAccount__c = a1.Id, ACROSS_ROTE_EXACTSID__c = e1.Id);
        Case mismatched = new Case(ACROSS_FinalAccount__c = a1.Id, ACROSS_FINAL_EXACTSID__c = e2.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_SALES_EXACTSID__c = e2.Id, ACROSS_RouteAccount__c = a1.Id, ACROSS_ROTE_EXACTSID__c = e2.Id);
        Test.startTest();
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{fromAccount, fromExacts, matched, mismatched}, null);
        e1.OPEN_FLG__c = '非公開';
        update e1;
        Case outOfScope = new Case(ACROSS_FinalAccount__c = a1.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_RouteAccount__c = a1.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{outOfScope}, null);
        Test.stopTest();
    }

    // 更新：変更／クリア／未変更時の分岐を3顧客区分でまとめて確認する。
    @isTest
    static void testSyncAccountAndExactsUpdate() {
        EXACTS_KOKYAKU__c e1 = createSyncTestExacts('同期更新顧客1', '公開', 'SSS');
        EXACTS_KOKYAKU__c e2 = createSyncTestExacts('同期更新顧客2', '公開', 'SSS');
        Account a1 = createSyncTestAccount(e1);
        Account a2 = createAdditionalSyncTestAccount(a1, e2);
        Id rtId = CRM_CommonRecordTypeUtils.getRecordTypeIdByObjectNameAndDeveloperName('Case', System.Label.CRM_CASE_RECORDTYPE_DEVNAME_RS);
        Case saved = new Case(RecordTypeId = rtId);
        CRM_Trigger.stopTranTrigger();
        try {
            insert saved;
        } finally {
            CRM_Trigger.begTranTrigger();
        }
        Case oldAll = new Case(Id = saved.Id, ACROSS_FinalAccount__c = a1.Id, ACROSS_FINAL_EXACTSID__c = e1.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_SALES_EXACTSID__c = e1.Id, ACROSS_RouteAccount__c = a1.Id, ACROSS_ROTE_EXACTSID__c = e1.Id);
        Map<Id, Case> oldMap = new Map<Id, Case>{saved.Id => oldAll};
        Test.startTest();
        // AccountとEXACTSを両方変更し、Accountのみ指定する。
        Case accountOnly = new Case(Id = saved.Id, ACROSS_FinalAccount__c = a2.Id, ACROSS_SalesAccount__c = a2.Id, ACROSS_RouteAccount__c = a2.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{accountOnly}, oldMap);

        // AccountとEXACTSを両方変更し、EXACTSのみ指定する。
        Case exactsOnly = new Case(Id = saved.Id, ACROSS_FINAL_EXACTSID__c = e2.Id, ACROSS_SALES_EXACTSID__c = e2.Id, ACROSS_ROTE_EXACTSID__c = e2.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{exactsOnly}, oldMap);

        // Accountのみ変更した場合は、新しいAccountのEXACTSを設定する。
        Case accountChanged = new Case(Id = saved.Id, ACROSS_FinalAccount__c = a2.Id, ACROSS_FINAL_EXACTSID__c = e1.Id, ACROSS_SalesAccount__c = a2.Id, ACROSS_SALES_EXACTSID__c = e1.Id, ACROSS_RouteAccount__c = a2.Id, ACROSS_ROTE_EXACTSID__c = e1.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{accountChanged}, oldMap);

        // EXACTSのみ変更した場合は、対応するAccountへ切り替える。
        Case exactsChanged = new Case(Id = saved.Id, ACROSS_FinalAccount__c = a1.Id, ACROSS_FINAL_EXACTSID__c = e2.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_SALES_EXACTSID__c = e2.Id, ACROSS_RouteAccount__c = a1.Id, ACROSS_ROTE_EXACTSID__c = e2.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{exactsChanged}, oldMap);

        // Accountのみクリアする。
        Case clearAccount = new Case(Id = saved.Id, ACROSS_FINAL_EXACTSID__c = e1.Id, ACROSS_SALES_EXACTSID__c = e1.Id, ACROSS_ROTE_EXACTSID__c = e1.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{clearAccount}, oldMap);

        // EXACTSのみクリアする。
        Case clearExacts = new Case(Id = saved.Id, ACROSS_FinalAccount__c = a1.Id, ACROSS_SalesAccount__c = a1.Id, ACROSS_RouteAccount__c = a1.Id);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{clearExacts}, oldMap);

        // Account変更なし・EXACTS変更なしの再同期。
        Case unchanged = oldAll.clone(true, false, false, false);
        ACR_CaseTriggerHandlerForRS.syncAccountAndExacts(new List<Case>{unchanged}, oldMap);

        Test.stopTest();
    }
// SFA-ACROSS連携 Add by lixiang end
}
