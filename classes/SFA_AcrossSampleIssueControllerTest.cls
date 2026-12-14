@IsTest
private class SFA_AcrossSampleIssueControllerTest {
    private static final String MARKER = '[SFA_ACROSS_FILE_TYPE=';

    @TestSetup
    static void setupData() {
        SFA_AcrossSampleTestData.createOpportunityData();
    }

    @IsTest
    static void initReturnsEligibleProductAndManagedFiles() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        OpportunityLineItem line = SFA_AcrossSampleTestData.getLineItem(opp.Id);
        ProductMaster__c master = SFA_AcrossSampleTestData.getProductMaster();
        // 名称順では先頭だが、対象カテゴリ外。
        SFA_AcrossSampleTestData.createProductMaster('UTQM900-0', 'UTQM9000', 'OUTSIDE');
        Id managed = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'managed', MARKER + 'OTHER]');
        SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'unmanaged', '通常添付');
        SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'invalid', MARKER + 'INVALID]');

        Test.startTest();
        SFA_AcrossSampleIssueController.InitResponse init = SFA_AcrossSampleIssueController.initData(opp.Id);
        SFA_AcrossSampleIssueController.ProductMasterInfo product =
            SFA_AcrossSampleIssueController.getProductMasterInfo(master.Id);
        Test.stopTest();

        System.assertEquals(1, init.products.size());
        System.assertEquals(line.Id, init.products[0].opportunityLineItemId);
        System.assertEquals(master.Id, init.products[0].productMasterId);
        System.assertEquals(master.Name, product.productMasterName);
        System.assertEquals(master.ACROSS_HIN_CD__c, product.productMasterCode);
        System.assertEquals(opp.AccountId, init.custInfo.finalAccountId);
        System.assertEquals(1, init.uploadedFiles.size());
        System.assertEquals(managed, init.uploadedFiles[0].documentId);
        System.assertEquals('OTHER', init.uploadedFiles[0].fileType);

        Set<String> expectedOptions = new Set<String>{'TS', 'ES', '評価ボード', '外形サンプル'};
        for (SFA_AcrossSampleIssueController.PicklistOption option : init.sampleStatusOptions) {
            System.assert(expectedOptions.contains(option.value), option.value);
        }
    }

    @IsTest
    static void saveCreatesCaseAndMovesFileToCase() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        OpportunityLineItem line = SFA_AcrossSampleTestData.getLineItem(opp.Id);
        ProductMaster__c master = SFA_AcrossSampleTestData.getProductMaster();
        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'letter', MARKER + 'SWIR]');
        SFA_AcrossSampleIssueController.SaveRequest request = newSaveRequest(opp, line.Id, master.Id, documentId);

        Test.startTest();
        SFA_AcrossSampleIssueController.SaveResponse response =
            SFA_AcrossSampleIssueController.save(JSON.serialize(request));
        Test.stopTest();

        System.assertEquals(System.Label.SFA_ACR_MSG_SampleRequestSubmitted, response.message);
        List<Case> records = [
            SELECT RecordType.DeveloperName, OpportunityLineItem__c, AcrSendStatus__c, ACROSS_HIN_NAME__c,
                   ACROSS_REQ_PRICE__c, ACROSS_REQ_QTY__c, OppoMailTo__c, OppoMailCc7__c
            FROM Case WHERE Opportunity__c = :opp.Id
        ];
        System.assertEquals(1, records.size());
        Case saved = records[0];
        System.assertEquals('Sample_Request', saved.RecordType.DeveloperName);
        System.assertEquals(line.Id, saved.OpportunityLineItem__c);
        System.assertEquals('発行済', saved.AcrSendStatus__c);
        System.assertEquals(master.Id, saved.ACROSS_HIN_NAME__c);
        System.assertEquals(125.50, saved.ACROSS_REQ_PRICE__c);
        System.assertEquals(request.requestQty, saved.ACROSS_REQ_QTY__c);
        System.assertEquals(request.toUserId, saved.OppoMailTo__c);
        System.assertEquals(request.cc7UserId, saved.OppoMailCc7__c);

        Map<Id, String> visibilityByRecord = new Map<Id, String>();
        for (ContentDocumentLink link : [
            SELECT LinkedEntityId, Visibility FROM ContentDocumentLink WHERE ContentDocumentId = :documentId
        ]) {
            visibilityByRecord.put(link.LinkedEntityId, link.Visibility);
        }
        System.assertEquals('InternalUsers', visibilityByRecord.get(saved.Id));
        System.assertEquals(false, visibilityByRecord.containsKey(opp.Id));
    }

    @IsTest
    static void saveRejectsUnmanagedAttachment() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'unmanaged', '通常添付');
        SFA_AcrossSampleIssueController.SaveRequest request = newSaveRequest(
            opp, SFA_AcrossSampleTestData.getLineItem(opp.Id).Id,
            SFA_AcrossSampleTestData.getProductMaster().Id, documentId
        );

        Test.startTest();
        try {
            SFA_AcrossSampleIssueController.save(JSON.serialize(request));
            System.assert(false, '管理マーカーのない資料は発行対象外です。');
        } catch (AuraHandledException expected) {
            System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Opportunity__c = :opp.Id]);
            System.assertEquals(1, [
                SELECT COUNT() FROM ContentDocumentLink
                WHERE LinkedEntityId = :opp.Id AND ContentDocumentId = :documentId
            ]);
        }
        Test.stopTest();
    }

    @IsTest
    static void updateAndDeleteManagedFileKeepsOtherLink() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'shared', '元の説明');
        insert new ContentDocumentLink(
            LinkedEntityId = opp.AccountId,
            ContentDocumentId = documentId,
            ShareType = 'V'
        );

        Test.startTest();
        SFA_AcrossSampleIssueController.updateUploadedFileType(opp.Id, documentId, 'SPACE');
        SFA_AcrossSampleIssueController.updateUploadedFileType(opp.Id, documentId, 'OTHER');
        ContentVersion version = [
            SELECT Description FROM ContentVersion WHERE ContentDocumentId = :documentId AND IsLatest = true
        ];
        System.assertEquals(MARKER + 'OTHER]\n元の説明', version.Description);
        SFA_AcrossSampleIssueController.deleteUploadedFile(opp.Id, documentId);
        Test.stopTest();

        System.assertEquals(0, [
            SELECT COUNT() FROM ContentDocumentLink
            WHERE LinkedEntityId = :opp.Id AND ContentDocumentId = :documentId
        ]);
        System.assertEquals(1, [
            SELECT COUNT() FROM ContentDocumentLink
            WHERE LinkedEntityId = :opp.AccountId AND ContentDocumentId = :documentId
        ]);
        System.assertEquals(1, [SELECT COUNT() FROM ContentDocument WHERE Id = :documentId]);
    }

    @IsTest
    static void rejectsChangingUnlinkedFileAndDeletingUnmanagedFile() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'unmanaged', '通常添付');

        Test.startTest();
        try {
            SFA_AcrossSampleIssueController.updateUploadedFileType(opp.AccountId, documentId, 'OTHER');
            System.assert(false, '関連付けのない資料の種別変更はエラーになる必要があります。');
        } catch (AuraHandledException expected) {
            System.assertEquals(0, [
                SELECT COUNT() FROM ContentDocumentLink
                WHERE LinkedEntityId = :opp.AccountId AND ContentDocumentId = :documentId
            ]);
        }
        try {
            SFA_AcrossSampleIssueController.deleteUploadedFile(opp.Id, documentId);
            System.assert(false, '管理マーカーのない資料は削除できません。');
        } catch (AuraHandledException expected) {
            System.assertEquals(1, [
                SELECT COUNT() FROM ContentDocumentLink
                WHERE LinkedEntityId = :opp.Id AND ContentDocumentId = :documentId
            ]);
        }
        Test.stopTest();
    }

    @IsTest
    static void historyShowsReturnedCaseAndResubmitUpdatesSameCase() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Case returnedCase = SFA_AcrossSampleTestData.createSampleCase(opp, 'Draft', '差戻し');
        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(returnedCase.Id, 'return-letter', '添付資料');
        SFA_AcrossSampleTestData.createLinkedFile(returnedCase.Id, 'direct-upload', '一般添付');
        ProductMaster__c replacement = SFA_AcrossSampleTestData.createProductMaster('UTQM901-A', 'UTQM901A', 'PAIAAZ');
        SFA_AcrossSampleIssueController.ResubmitRequest request = newResubmitRequest(opp.Id, returnedCase.Id);
        request.productMasterId = replacement.Id;
        request.uploadedFileIds = new List<Id>{documentId};
        request.requestPrice = 275.25;
        request.requestQty = 3;
        request.requestDelvDate = Date.today().addDays(21);
        request.currencyIsoCode = 'JPY';
        request.sampleStatus = 'ES';

        Test.startTest();
        SFA_AcrossSampleIssueController.updateHistoryFileType(returnedCase.Id, documentId, 'SWIR');
        List<SFA_AcrossSampleIssueController.HistoryRow> history = SFA_AcrossSampleIssueController.getIssueHistory(opp.Id);
        SFA_AcrossSampleIssueController.HistoryCaseDetail detail =
            SFA_AcrossSampleIssueController.getIssueHistoryDetail(opp.Id, returnedCase.Id);
        SFA_AcrossSampleIssueController.SaveResponse response =
            SFA_AcrossSampleIssueController.resubmitReturnedCase(JSON.serialize(request));
        Test.stopTest();

        System.assertEquals(1, history.size());
        System.assertEquals(returnedCase.Id, history[0].caseId);
        System.assertEquals(true, history[0].canResubmit);
        System.assertEquals(1, detail.uploadedFiles.size());
        System.assertEquals(documentId, detail.uploadedFiles[0].documentId);
        System.assertEquals(SFA_AcrossSampleIssueController.getUserName(UserInfo.getUserId()), detail.toUserName);
        System.assertEquals(System.Label.SFA_ACR_MSG_SampleRequestResubmitted, response.message);
        Case saved = [
            SELECT AcrSendStatus__c, OpportunityLineItem__c, ACROSS_HIN_NAME__c, ACROSS_REQ_PRICE__c, ACROSS_REQ_QTY__c
            FROM Case WHERE Id = :returnedCase.Id
        ];
        System.assertEquals('発行済', saved.AcrSendStatus__c);
        System.assertEquals(returnedCase.OpportunityLineItem__c, saved.OpportunityLineItem__c);
        System.assertEquals(replacement.Id, saved.ACROSS_HIN_NAME__c);
        System.assertEquals(request.requestPrice, saved.ACROSS_REQ_PRICE__c);
        System.assertEquals(request.requestQty, saved.ACROSS_REQ_QTY__c);
        List<SFA_AcrossSampleIssueController.HistoryRow> afterHistory =
            SFA_AcrossSampleIssueController.getIssueHistory(opp.Id);
        System.assertEquals(1, afterHistory.size());
        System.assertEquals(returnedCase.Id, afterHistory[0].caseId);
        System.assertEquals(false, afterHistory[0].canResubmit);
    }

    @IsTest
    static void resubmitRejectsCaseFromAnotherOpportunity() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Case returnedCase = SFA_AcrossSampleTestData.createSampleCase(opp, 'Draft', '差戻し');
        Opportunity original = [
            SELECT AccountId, StageName, CloseDate, CurrencyIsoCode, Pricebook2Id, SalesCompany__c
            FROM Opportunity WHERE Id = :opp.Id
        ];
        Opportunity otherOpp = original.clone(false, false, false, false);
        otherOpp.Name = 'UT Other Sample Opportunity';
        insert otherOpp;
        SFA_AcrossSampleIssueController.ResubmitRequest request = newResubmitRequest(otherOpp.Id, returnedCase.Id);

        Test.startTest();
        try {
            SFA_AcrossSampleIssueController.resubmitReturnedCase(JSON.serialize(request));
            System.assert(false, '別商談のケースは再発行できません。');
        } catch (AuraHandledException expected) {
            System.assertEquals('差戻し', [SELECT AcrSendStatus__c FROM Case WHERE Id = :returnedCase.Id].AcrSendStatus__c);
        }
        Test.stopTest();
    }

    @IsTest
    static void swirProductRequiresSwirAttachment() {
        String prefix;
        for (SWIR_ProductSetting__mdt setting : SWIR_ProductSetting__mdt.getAll().values()) {
            if (String.isNotBlank(setting.ProductPrefix__c)) {
                prefix = setting.ProductPrefix__c;
                break;
            }
        }
        System.assertNotEquals(null, prefix, '有効な SWIR_ProductSetting__mdt の Prefix が必要です。');
        ProductMaster__c swir = SFA_AcrossSampleTestData.createProductMaster(prefix + 'UTQM', 'UTQMSWIR', 'DUKMHB');
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'other', MARKER + 'OTHER]');
        SFA_AcrossSampleIssueController.SaveRequest request = newSaveRequest(
            opp, SFA_AcrossSampleTestData.getLineItem(opp.Id).Id, swir.Id, documentId
        );
        System.assertEquals(true, SFA_AcrossSampleIssueController.getProductMasterInfo(swir.Id).isSwir);

        Test.startTest();
        try {
            SFA_AcrossSampleIssueController.save(JSON.serialize(request));
            System.assert(false, 'SWIR製品はSWIR種別の資料が必要です。');
        } catch (AuraHandledException expected) {
            System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Opportunity__c = :opp.Id]);
        }
        Test.stopTest();
    }

    @IsTest
    static void saveSetsAcrossCustomerFromSalesCompanyMetadata() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        AccountNmSetting__mdt sonyHk = requireSonyHkSetting();
        setSalesCompany04(opp.Id);

        Id expectedCustomerId;
        if (String.isNotBlank(sonyHk.AcrossCustFullName__c) || String.isNotBlank(sonyHk.AcrossCustName__c)) {
            // 既存データのIDはテストデータに含まれないため、設定された名称で一致させる。
            ACROSS_CUST__c customer = new ACROSS_CUST__c(
                Name = String.isBlank(sonyHk.AcrossCustName__c) ? 'UT ACR HK' : sonyHk.AcrossCustName__c.trim(),
                CustomerFullName__c = String.isBlank(sonyHk.AcrossCustFullName__c)
                    ? 'UT ACR HK Customer'
                    : sonyHk.AcrossCustFullName__c.trim()
            );
            insert customer;
            expectedCustomerId = customer.Id;
        }

        Id documentId = SFA_AcrossSampleTestData.createLinkedFile(opp.Id, 'across-customer-letter', MARKER + 'SWIR]');
        SFA_AcrossSampleIssueController.SaveRequest request = newSaveRequest(
            opp, SFA_AcrossSampleTestData.getLineItem(opp.Id).Id,
            SFA_AcrossSampleTestData.getProductMaster().Id, documentId
        );

        Test.startTest();
        SFA_AcrossSampleIssueController.save(JSON.serialize(request));
        Test.stopTest();

        Case saved = [SELECT ACROSS_CUST_NM__c FROM Case WHERE Opportunity__c = :opp.Id];
        System.assertEquals(expectedCustomerId, saved.ACROSS_CUST_NM__c, '販社設定から顧客略称を設定する。');
    }

    @IsTest
    static void initDataReturnsSonyHkSalesAccount() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        AccountNmSetting__mdt sonyHk = requireSonyHkSetting();
        System.assert(String.isNotBlank(sonyHk.AccountName__c), 'Sony_HK に取引先名の設定が必要です。');

        Account sales = new Account(Name = sonyHk.AccountName__c.trim(), IsDelete__c = false, CountryRegion__c = 'Japan');
        insert sales;
        setSalesCompany04(opp.Id);

        Test.startTest();
        SFA_AcrossSampleIssueController.InitResponse response = SFA_AcrossSampleIssueController.initData(opp.Id);
        Test.stopTest();

        System.assertEquals('04', response.salesCompanyCode);
        System.assertEquals(sales.Id, response.custInfo.salesCompanyAccountId, '販社04はSony_HKの取引先を表示する。');
        System.assertEquals(sales.Name, response.custInfo.salesCustName);
    }

    private static AccountNmSetting__mdt requireSonyHkSetting() {
        AccountNmSetting__mdt setting = AccountNmSetting__mdt.getInstance('Sony_HK');
        System.assertNotEquals(null, setting, 'Sony_HK の販社設定が必要です。');
        return setting;
    }

    private static void setSalesCompany04(Id opportunityId) {
        System.assertEquals(false, Opportunity.SalesCompany__c.getDescribe().isCalculated(),
            '販売会社が数式項目の場合は、販社04になる元データをテストで設定してください。');
        Opportunity updateRecord = new Opportunity(Id = opportunityId);
        updateRecord.put('SalesCompany__c', '04');
        update updateRecord;
    }

    @IsTest
    static void routeCustomerInfoReturnsSelectedAccount() {
        Account route = new Account(Name = 'UT ACR Picked Route', IsDelete__c = false, CountryRegion__c = 'Japan');
        if (Account.AgencyCustomerFlag__c.getDescribe().isCreateable()) {
            route.put('AgencyCustomerFlag__c', true);
        }
        insert route;

        SFA_AcrossSampleIssueController.RouteCustomerOption option =
            SFA_AcrossSampleIssueController.getRouteCustomerInfo(route.Id);

        System.assertEquals(route.Id, option.accountId);
        System.assertEquals(route.Name, option.accountName);
        System.assertEquals(null, option.exactSidId, '未審査の代理店には審査情報がない。');
    }

    @IsTest
    static void deleteHistoryFileRemovesOnlyManagedCaseLink() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Case returned = SFA_AcrossSampleTestData.createSampleCase(opp, 'Draft', '差戻し');
        Id managedId = SFA_AcrossSampleTestData.createLinkedFile(returned.Id, 'managed-history', MARKER + 'OTHER]');
        Id unmanagedId = SFA_AcrossSampleTestData.createLinkedFile(returned.Id, 'standard-file', '通常添付');
        insert new ContentDocumentLink(
            ContentDocumentId = managedId, LinkedEntityId = opp.Id, ShareType = 'V'
        );

        Test.startTest();
        try {
            SFA_AcrossSampleIssueController.deleteHistoryFile(returned.Id, unmanagedId);
            System.assert(false, '管理マーカーがない添付資料は削除できない。');
        } catch (AuraHandledException expected) {
            System.assertEquals(1, [
                SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :returned.Id AND ContentDocumentId = :unmanagedId
            ]);
        }
        SFA_AcrossSampleIssueController.deleteHistoryFile(returned.Id, managedId);
        Test.stopTest();

        System.assertEquals(0, [
            SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :returned.Id AND ContentDocumentId = :managedId
        ]);
        System.assertEquals(1, [
            SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :opp.Id AND ContentDocumentId = :managedId
        ]);
    }

    private static SFA_AcrossSampleIssueController.SaveRequest newSaveRequest(
        Opportunity opp, Id lineId, Id productId, Id documentId
    ) {
        SFA_AcrossSampleIssueController.SaveRequest request = new SFA_AcrossSampleIssueController.SaveRequest();
        request.opportunityId = opp.Id;
        request.opportunityLineItemIds = new List<Id>{lineId};
        request.uploadedFileIds = new List<Id>{documentId};
        request.toUserId = String.valueOf(UserInfo.getUserId());
        request.cc7UserId = request.toUserId;
        request.sampleStatus = 'TS';
        request.currencyIsoCode = 'JPY';
        request.requestQty = 2;
        request.requestDelvDate = Date.today().addDays(14);
        request.remarks = 'UT sample request';
        SFA_AcrossSampleIssueController.ProductMasterSelection selection =
            new SFA_AcrossSampleIssueController.ProductMasterSelection();
        selection.opportunityLineItemId = lineId;
        selection.productMasterId = productId;
        selection.requestPrice = 125.50;
        request.productMasterSelections = new List<SFA_AcrossSampleIssueController.ProductMasterSelection>{selection};
        return request;
    }

    private static SFA_AcrossSampleIssueController.ResubmitRequest newResubmitRequest(Id opportunityId, Id caseId) {
        SFA_AcrossSampleIssueController.ResubmitRequest request = new SFA_AcrossSampleIssueController.ResubmitRequest();
        request.opportunityId = opportunityId;
        request.targetCaseId = caseId;
        request.toUserId = String.valueOf(UserInfo.getUserId());
        return request;
    }
}
