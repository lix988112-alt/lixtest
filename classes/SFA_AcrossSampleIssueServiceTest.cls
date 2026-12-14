@IsTest
private class SFA_AcrossSampleIssueServiceTest {
    @IsTest
    static void syncSwirUsesProductMasterAndClearsMissingProduct() {
        String prefix;
        for (SWIR_ProductSetting__mdt setting : SWIR_ProductSetting__mdt.getAll().values()) {
            if (String.isNotBlank(setting.ProductPrefix__c)) {
                prefix = setting.ProductPrefix__c;
                break;
            }
        }
        System.assertNotEquals(null, prefix, '有効な SWIR_ProductSetting__mdt の Prefix が必要です。');
        ProductMaster__c product =
            SFA_AcrossSampleTestData.createProductMaster(prefix + 'UTQM', 'UTQMSWIR', 'DUKMHB');
        Case withProduct = new Case(ACROSS_HIN_NAME__c = product.Id);
        Case withoutProduct = new Case(ACROSS_IsSWIRProduct__c = 'Yes');

        SFA_AcrossSampleIssueService.syncSwirProduct(new List<Case>{withProduct, withoutProduct}, null);
        System.assertEquals('Yes', withProduct.ACROSS_IsSWIRProduct__c);
        System.assertEquals('No', withoutProduct.ACROSS_IsSWIRProduct__c);
        System.assertEquals(false, SFA_AcrossSampleIssueService.isSwirProduct(null));
    }

    @IsTest
    static void removalComparesUniqueRecipientsAcrossAllSlots() {
        String userId = String.valueOf(UserInfo.getUserId());
        Case original = new Case(OppoMailTo__c = userId, OppoMailCc4__c = userId, OppoMailCc6__c = 'invalid');
        Case movedToCc7 = new Case(OppoMailCc7__c = userId);
        Case stillCreator = new Case(OppoMailToSampleCreater__c = userId);

        System.assertEquals(false, SFA_AcrossSampleIssueService.hasRemovedRecipients(movedToCc7, original));
        System.assertEquals(false, SFA_AcrossSampleIssueService.hasRemovedRecipients(stillCreator, original));
        System.assertEquals(true, SFA_AcrossSampleIssueService.hasRemovedRecipients(new Case(), original));
        System.assertEquals(false, SFA_AcrossSampleIssueService.hasRemovedRecipients(new Case(), new Case(OppoMailCc6__c = 'invalid')));
        System.assertEquals(false, SFA_AcrossSampleIssueService.hasRemovedRecipients(null, original));
    }

    @IsTest
    static void noNotificationForMissingRecipientOrUnchangedAndCanceledCases() {
        String userId = String.valueOf(UserInfo.getUserId());
        // 通知判定にだけ使用するID。Caseは登録しない。
        Id caseId = Id.valueOf('500000000000001');
        Date deliveryDate = Date.today().addDays(10);
        Case before = new Case(Id = caseId, Status = 'Draft', ACROSS_DELV_DATE__c = deliveryDate,
            ACROSS_FIX_PRIC__c = 100, OppoMailTo__c = userId);
        Case after = before.clone(true, false, false, false);

        Test.startTest();
        Map<Id, Case> previousById = new Map<Id, Case>{caseId => before};
        SFA_AcrossSampleIssueService.notifySampleRequestChanged(new List<Case>{after}, previousById);
        System.assertEquals(0, Limits.getEmailInvocations(), '納期に変更がない場合は通知しない。');

        after.ACROSS_FIX_PRIC__c = 200;
        SFA_AcrossSampleIssueService.notifySampleRequestChanged(new List<Case>{after}, previousById);
        System.assertEquals(0, Limits.getEmailInvocations(), '価格のみ変更した場合は通知しない。');

        before.Status = 'CANCEL';
        after.Status = 'CANCEL';
        after.ACROSS_DELV_DATE__c = deliveryDate.addDays(1);
        SFA_AcrossSampleIssueService.notifySampleRequestChanged(new List<Case>{after}, previousById);
        System.assertEquals(0, Limits.getEmailInvocations(), 'CANCEL状態では納期が変更されても通知しない。');

        before.Status = 'Draft';
        after.Status = 'Draft';
        after.OppoMailTo__c = null;
        SFA_AcrossSampleIssueService.notifySampleRequestChanged(new List<Case>{after}, previousById);
        System.assertEquals(0, Limits.getEmailInvocations(), 'To未設定の場合は納期が変更されても通知しない。');

        SFA_AcrossSampleIssueService.sendNotification(
            new List<Case>{new Case(OppoMailCc7__c = 'invalid')},
            'Unused_Test_Template',
            false
        );
        System.assertEquals(0, Limits.getEmailInvocations(), '無効な宛先には送信しない。');
        Test.stopTest();
    }


    @IsTest
    static void sendNotificationInvokesEmailForEligibleRecipient() {
        User recipient = createEligibleUser();
        System.assert(
            CRM_Utils.getActiveUser(new Set<Id>{recipient.Id}).contains(recipient.Id),
            'テストユーザが CRM_Utils のメール送信対象条件を満たす必要があります。'
        );
        System.assert([
            SELECT COUNT() FROM OrgWideEmailAddress WHERE Address = 'noreply-semicon-crm@sony.com'
        ] > 0, '通知用の組織のメールアドレスが必要です。');

        Case request = createSampleCase();
        request.OppoMailTo__c = String.valueOf(recipient.Id);
        request.OppoMailToSampleCreater__c = null;

        EmailTemplate template = new EmailTemplate(
            Name = 'UT Sample Request Notification',
            DeveloperName = 'UT_SFA_AcrossSampleIssueService',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Encoding = 'UTF-8',
            IsActive = true,
            Subject = 'UT Sample Request',
            Body = 'UT Sample Request notification'
        );
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert template;
        }

        Test.startTest();
        SFA_AcrossSampleIssueService.sendNotification(
            new List<Case>{new Case(), request}, template.DeveloperName, false
        );
        System.assertEquals(1, Limits.getEmailInvocations(), '有効な宛先があるCaseの通知を送信する。');
        Test.stopTest();
    }

    @IsTest
    static void syncSharesGrantsEditOnce() {
        User recipient = createEligibleUser();
        Case request = createCaseForSharing(recipient.Id);
        List<Case> target = new List<Case>{request};

        Test.startTest();
        SFA_AcrossSampleIssueService.syncShares(target, null);
        assertManualEditShare(request.Id, recipient.Id, '有資格の宛先にManual共有を作成する。');

        SFA_AcrossSampleIssueService.syncShares(target, null);
        assertManualEditShare(request.Id, recipient.Id, '共有を重複作成しない。');
        Test.stopTest();
    }

    @IsTest
    static void syncSharesRestoresEditWhenDeleteFlagIsCleared() {
        User recipient = createEligibleUser();
        Case current = createCaseForSharing(recipient.Id);
        current.DeleteFlg__c = false;
        Case previous = current.clone(true, false, false, false);
        previous.DeleteFlg__c = true;
        List<Case> target = new List<Case>{current};

        Test.startTest();
        SFA_AcrossSampleIssueService.syncShares(target, new Map<Id, Case>{current.Id => current});
        System.assertEquals(0, manualShares(current.Id, recipient.Id).size(), '変更なしの場合は共有を作成しない。');

        SFA_AcrossSampleIssueService.syncShares(target, new Map<Id, Case>{current.Id => previous});
        assertManualEditShare(current.Id, recipient.Id, '削除フラグ解除後に共有を再作成する。');
        Test.stopTest();
    }

    private static Case createSampleCase() {
        SFA_AcrossSampleTestData.createOpportunityData();
        return SFA_AcrossSampleTestData.createSampleCase(
            SFA_AcrossSampleTestData.getOpportunity(), 'Draft', '発行済'
        );
    }

    private static Case createCaseForSharing(Id recipientId) {
        Case request = createSampleCase();
        // Caseの更新トリガーを経由せず、Serviceへ渡す宛先を設定する。
        request = [
            SELECT Id, OwnerId, Status, ACROSS_JG_CTG__c, DeleteFlg__c, OppoMailTo__c, OppoMailCc1__c,
                   OppoMailCc2__c, OppoMailCc3__c, OppoMailCc4__c, OppoMailCc5__c,
                   OppoMailCc6__c, OppoMailCc7__c, OppoMailToSampleCreater__c
            FROM Case WHERE Id = :request.Id
        ];
        request.OppoMailCc7__c = String.valueOf(recipientId);
        request.OppoMailTo__c = String.valueOf(request.OwnerId);
        return request;
    }

    private static void assertManualEditShare(Id caseId, Id userId, String message) {
        List<CaseShare> shares = manualShares(caseId, userId);
        System.assertEquals(1, shares.size(), message);
        System.assertEquals('Edit', shares[0].CaseAccessLevel, message);
    }

    private static List<CaseShare> manualShares(Id caseId, Id userId) {
        return [
            SELECT CaseAccessLevel FROM CaseShare
            WHERE CaseId = :caseId AND UserOrGroupId = :userId AND RowCause = 'Manual'
        ];
    }

    private static User createEligibleUser() {
        String uniqueName = 'ut.sample.' + UserInfo.getOrganizationId() + '.' + DateTime.now().getTime()
            + '.' + Crypto.getRandomInteger() + '@example.com';
        User recipient = new User(
            ProfileId = UserInfo.getProfileId(),
            Username = uniqueName,
            Email = uniqueName,
            Alias = 'utsample',
            LastName = 'UT Sample Recipient',
            TimeZoneSidKey = 'Asia/Tokyo',
            LocaleSidKey = 'ja_JP',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'ja',
            IsActive = true,
            ACROSS_BU_USER__c = true
        );
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert recipient;
        }
        return recipient;
    }
}
