@IsTest
private class SFA_AcrossSampleReturnControllerTest {
    @TestSetup
    static void setupData() {
        SFA_AcrossSampleTestData.createOpportunityData();
    }

    @IsTest
    static void returnStoresTrimmedCommentAndRejectsSecondReturn() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Case request = SFA_AcrossSampleTestData.createSampleCase(opp, 'Draft', '発行済');

        Test.startTest();
        SFA_AcrossSampleIssueReturnController.returnCase(request.Id, '  納期を再確認してください。  ');
        Case returned = [
            SELECT Status, AcrSendStatus__c, AcrReturnReason__c
            FROM Case WHERE Id = :request.Id
        ];
        System.assertEquals('差戻し', returned.AcrSendStatus__c);
        System.assertEquals('納期を再確認してください。', returned.AcrReturnReason__c);
        System.assertEquals(request.Status, returned.Status);
        try {
            SFA_AcrossSampleIssueReturnController.returnCase(request.Id, '前回コメントの上書き');
            System.assert(false, '差戻し済みのケースは再度差戻しできません。');
        } catch (AuraHandledException expected) {
            System.assertEquals(returned.AcrReturnReason__c, [
                SELECT AcrReturnReason__c FROM Case WHERE Id = :request.Id
            ].AcrReturnReason__c);
        }
        Test.stopTest();
    }

    @IsTest
    static void returnRejectsBlankComment() {
        Opportunity opp = SFA_AcrossSampleTestData.getOpportunity();
        Case request = SFA_AcrossSampleTestData.createSampleCase(opp, 'Draft', '発行済');

        Test.startTest();
        try {
            SFA_AcrossSampleIssueReturnController.returnCase(request.Id, '   ');
            System.assert(false, '本社コメントは必須です。');
        } catch (AuraHandledException expected) {
            System.assertEquals('発行済', [
                SELECT AcrSendStatus__c FROM Case WHERE Id = :request.Id
            ].AcrSendStatus__c);
        }
        Test.stopTest();
    }

    @IsTest
    static void returnRejectsNullCaseId() {
        Test.startTest();
        try {
            SFA_AcrossSampleIssueReturnController.returnCase(null, '本社コメント');
            System.assert(false, 'ケースIDは必須です。');
        } catch (AuraHandledException expected) {
            System.assertEquals(0, Limits.getEmailInvocations());
        }
        Test.stopTest();
    }
}
