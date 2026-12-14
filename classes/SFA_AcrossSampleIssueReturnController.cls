/**
 * @author SGS Li xiang　新規　2026/11/16
 * サンプル依頼差戻し
 *
 * ACROSS側からSFA側へのサンプル依頼の差戻し処理を行う
 * LWCから呼び出される。
 */
public without sharing class SFA_AcrossSampleIssueReturnController {

    private static final String RETURN_EMAIL_TEMPLATE_NAME = 'AcrossSampleRequestIssuedReturn';
    private static final String RETURN_STATUS = '差戻し';

    @AuraEnabled
    public static void returnCase(Id caseId, String returnReason) {
        if (caseId == null) {
            throw new AuraHandledException('ケースIDを取得できませんでした。');
        }

        // 本社コメントの必須チェックを行う。
        if (String.isBlank(returnReason)) {
            throw new AuraHandledException('本社コメントを入力してください。');
        }
        String trimmedReturnReason = returnReason.trim();

        Savepoint sp = Database.setSavepoint();

        try {
            List<Case> records = [
                SELECT Id, RecordType.DeveloperName, Status, AcrSendStatus__c, AcrReturnReason__c,
                       Opportunity__c, OpportunityLineItem__c,
                       OppoMailTo__c, OppoMailCc1__c, OppoMailCc2__c, OppoMailCc3__c, OppoMailCc4__c,
                       OppoMailCc5__c, OppoMailCc6__c, OppoMailCc7__c, OppoMailToSampleCreater__c
                FROM Case
                WHERE Id = :caseId
                LIMIT 1
                FOR UPDATE
            ];

            Case targetCase = records[0];

            if (targetCase.AcrSendStatus__c == RETURN_STATUS) {
                throw new AuraHandledException('このケースは既に差戻しされています。');
            }

            // 差戻し状態と差戻し理由を更新する。
            targetCase.AcrSendStatus__c = RETURN_STATUS;
            targetCase.AcrReturnReason__c = trimmedReturnReason;
            update targetCase;
            // 商談なし---------------------------------------------start
            // 商談なしサンプル依頼の場合、SFA側ヘッダの差戻し情報も更新する。
            if (targetCase.RecordType.DeveloperName == 'Sample_Request'
                && targetCase.Opportunity__c == null && targetCase.OpportunityLineItem__c == null
                && targetCase.OppoMailTo__c != null && targetCase.Status != 'CANCEL') {
                updateSampleRequest(targetCase);
            }
            // 商談なし---------------------------------------------end
            // 差戻し通知メールを送信する。
            SFA_AcrossSampleIssueService.sendNotification(
                new List<Case>{ targetCase },
                RETURN_EMAIL_TEMPLATE_NAME,
                true
            );

        } catch (AuraHandledException e) {
            Database.rollback(sp);
            throw e;
        } catch (Exception e) {
            Database.rollback(sp);
            throw new AuraHandledException('差戻し処理に失敗しました。');
        }
    }
// 商談なし---------------------------------------------start
    /**
     * 商談なしサンプル依頼の差戻し情報を更新する。
     */
    private static void updateSampleRequest(Case targetCase) {
        List<SampleRequest__c> sampleRequests = [
            SELECT Id, Status__c, ReturnReason__c
            FROM SampleRequest__c
            WHERE Case__c = :targetCase.Id
            FOR UPDATE
        ];

        List<SampleRequest__c> updates = new List<SampleRequest__c>();
        for (SampleRequest__c sampleRequest : sampleRequests) {
            if (sampleRequest.Status__c != RETURN_STATUS
                || sampleRequest.ReturnReason__c != targetCase.AcrReturnReason__c) {
                sampleRequest.Status__c = RETURN_STATUS;
                sampleRequest.ReturnReason__c = targetCase.AcrReturnReason__c;
                updates.add(sampleRequest);
            }
        }
        if (!updates.isEmpty()) {
            update updates;
        }
    }
// 商談なし---------------------------------------------end
}
