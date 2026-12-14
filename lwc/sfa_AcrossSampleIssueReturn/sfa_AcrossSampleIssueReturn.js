import { LightningElement, api, wire } from 'lwc';
import returnCase from '@salesforce/apex/SFA_AcrossSampleIssueReturnController.returnCase';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord, getFieldValue, notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/Case.Status';
import SEND_STATUS_FIELD from '@salesforce/schema/Case.AcrSendStatus__c';
import RETURN_REASON_FIELD from '@salesforce/schema/Case.AcrReturnReason__c';

const CASE_FIELDS = [STATUS_FIELD, SEND_STATUS_FIELD, RETURN_REASON_FIELD];

export default class sfa_AcrossSampleIssueReturn extends LightningElement {
    @api recordId;

    returnReason = '';
    isProcessing = false;
    isLoading = true;
    loadError = false;
    caseStatus;
    acrSendStatus;

    // 対象ケースの最新情報を取得する。
    @wire(getRecord, { recordId: '$recordId', fields: CASE_FIELDS })
    wiredCase({ data, error }) {
        if (data) {
            const wasReadOnlyStatus = this.isReturned || this.isCancelled;
            this.caseStatus = getFieldValue(data, STATUS_FIELD);
            this.acrSendStatus = getFieldValue(data, SEND_STATUS_FIELD);
            // 差戻し済みの場合は登録済みの本社コメントを表示する。
            if (this.isReturned) {
                this.returnReason = getFieldValue(data, RETURN_REASON_FIELD) || '';
            } else if (this.isLoading || this.loadError || this.isCancelled || wasReadOnlyStatus) {
                this.returnReason = '';
            }
            this.loadError = false;
            this.isLoading = false;
        } else if (error) {
            this.loadError = true;
            this.isLoading = false;
            this.returnReason = '';
        }
    }

    get isReturned() {
        return this.acrSendStatus === '差戻し';
    }

    get isCancelled() {
        return this.caseStatus === 'CANCEL';
    }

    get isReadOnly() {
        return this.isLoading || this.loadError || this.isReturned || this.isCancelled;
    }

    get isCommentRequired() {
        return !this.isReadOnly;
    }

    get isExecuteDisabled() {
        return this.isReadOnly || this.isProcessing || !(this.returnReason || '').trim();
    }

    get statusMessage() {
        if (this.loadError) return 'ケース情報の取得に失敗しました。画面を閉じて、再度お試しください。';
        if (this.isLoading) return '';
        if (this.isCancelled) return 'キャンセルされたケースは差戻しできません。';
        if (this.isReturned) return 'このケースは既に差戻しされています。';
        return '';
    }

    handleReasonChange(event) {
        if (!this.isReadOnly && !this.isProcessing) this.returnReason = event.target.value;
    }

    async handleReturn() {
        // 二重実行を防止する。
        if (this.isExecuteDisabled) return;

        // 本社コメントの必須チェックを行う（空白のみの入力も不可）。
        const textarea = this.template.querySelector('lightning-textarea');
        if (!textarea) return;

        const reason = (this.returnReason || '').trim();

        if (!reason) {
            // 空白のみの場合も標準の必須エラーを表示する。
            this.returnReason = '';
            textarea.value = '';
        }

        if (!textarea.reportValidity() || !reason) {
            textarea.focus();
            return;
        }

        this.isProcessing = true;

        try {
            await returnCase({
                caseId: this.recordId,
                returnReason: reason
            });

            this.showToast('成功', 'SFAに差戻しました。', 'success');

            // 参照モードへの切替表示を防ぐため、画面を閉じてからレコード情報を更新する。
            this.dispatchEvent(new CloseActionScreenEvent());
            try {
                await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
            } catch (refreshError) {
                this.showToast('警告', '差戻しは完了しましたが、画面の更新に失敗しました。', 'warning');
            }

        } catch (error) {
            this.showToast(
                'エラー',
                error?.body?.message || '差戻し処理に失敗しました。',
                'error'
            );
        } finally {
            this.isProcessing = false;
        }
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}