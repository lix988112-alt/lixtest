@IsTest
public class SFA_AcrossSampleTestData {
    public static final String ACCOUNT_NAME = 'UT Sample Customer';
    public static final String OPPORTUNITY_NAME = 'UT Sample Opportunity';
    public static final String PRODUCT_BASE = 'UTQM900';
    public static final String MASTER_NAME = 'UTQM900-A';

    public static void createOpportunityData() {
        Account customer = new Account(Name = ACCOUNT_NAME, CountryRegion__c = 'Japan');
        insert customer;

        OpportunityStage stage = [
            SELECT ApiName FROM OpportunityStage
            WHERE IsActive = true AND IsClosed = false
            ORDER BY SortOrder LIMIT 1
        ];
        Id pricebookId = Test.getStandardPricebookId();
        Opportunity opportunity = new Opportunity(
            Name = OPPORTUNITY_NAME,
            AccountId = customer.Id,
            StageName = stage.ApiName,
            CloseDate = Date.today().addDays(30),
            Pricebook2Id = pricebookId,
            CurrencyIsoCode = UserInfo.getDefaultCurrency()
        );
        insert opportunity;

        Product2 product = new Product2(Name = PRODUCT_BASE + '-01', IsActive = true);
        insert product;
        PricebookEntry entry = new PricebookEntry(
            Pricebook2Id = pricebookId,
            Product2Id = product.Id,
            CurrencyIsoCode = opportunity.CurrencyIsoCode,
            UnitPrice = 100,
            IsActive = true
        );
        insert entry;
        insert new OpportunityLineItem(
            OpportunityId = opportunity.Id,
            PricebookEntryId = entry.Id,
            Quantity = 1,
            UnitPrice = 100
        );
        createProductMaster(MASTER_NAME, 'UTQM900A', 'DUKMHB');
    }

    public static ProductMaster__c createProductMaster(String name, String code, String category) {
        // 製品マスタに組織固有の必須項目がある場合はここで設定する。
        ProductMaster__c product = new ProductMaster__c(
            Name = name,
            ACROSS_HIN_CD__c = code,
            ACROSS_ESCS_KBN__c = 'S',
            ConsolidatedCategory__c = category
        );
        insert product;
        return product;
    }

    public static Opportunity getOpportunity() {
        return [SELECT Id, AccountId, CurrencyIsoCode FROM Opportunity WHERE Name = :OPPORTUNITY_NAME LIMIT 1];
    }

    public static OpportunityLineItem getLineItem(Id opportunityId) {
        return [SELECT Id FROM OpportunityLineItem WHERE OpportunityId = :opportunityId LIMIT 1];
    }

    public static ProductMaster__c getProductMaster() {
        return [SELECT Id, Name, ACROSS_HIN_CD__c FROM ProductMaster__c WHERE Name = :MASTER_NAME LIMIT 1];
    }

    public static Case createSampleCase(Opportunity opportunity, String status, String issueStatus) {
        Schema.RecordTypeInfo recordType =
            Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Sample_Request');
        System.assertNotEquals(null, recordType, 'Sample_Request レコードタイプが必要です。');

        Case request = new Case(
            RecordTypeId = recordType.getRecordTypeId(),
            Subject = 'UT Sample Request',
            Status = status,
            Opportunity__c = opportunity.Id,
            OpportunityLineItem__c = getLineItem(opportunity.Id).Id,
            ACROSS_FinalAccount__c = opportunity.AccountId,
            ACROSS_HIN_NAME__c = getProductMaster().Id,
            AcrSendStatus__c = issueStatus,
            ACROSS_SMPL_ST__c = 'TS',
            ACROSS_REQ_QTY__c = 1,
            ACROSS_REQ_PRICE__c = 100,
            ACROSS_REQ_DELV_DATE__c = Date.today().addDays(14),
            ACROSS_CURR__c = 'JPY',
            OppoMailTo__c = String.valueOf(UserInfo.getUserId()),
            OppoMailToSampleCreater__c = String.valueOf(UserInfo.getUserId())
        );
        insert request;
        return request;
    }

    public static Id createLinkedFile(Id recordId, String title, String description) {
        ContentVersion version = new ContentVersion(
            Title = title,
            PathOnClient = title + '.txt',
            VersionData = Blob.valueOf('Sample Request Apex test'),
            FirstPublishLocationId = recordId,
            Description = description
        );
        insert version;
        return [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :version.Id].ContentDocumentId;
    }
}
