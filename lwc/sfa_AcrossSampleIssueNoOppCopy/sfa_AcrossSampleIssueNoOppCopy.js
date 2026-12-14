import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Sfa_AcrossSampleIssueNoOppCopy extends NavigationMixin(LightningElement) {
    @api recordId;

    // コピー発行画面を開く。
    @api
    invoke() {
        if (!this.recordId) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'エラー',
                message: 'コピー元のサンプル依頼を取得できませんでした。',
                variant: 'error'
            }));
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__component',
            attributes: { componentName: 'c__sfa_AcrossSampleIssueNoOpp' },
            state: {
                c__mode: 'copy',
                c__sampleRequestId: this.recordId,
                uid: `sampleRequestCopy-${this.recordId}`
            }
        });
    }
}
