import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { RefreshEvent } from 'lightning/refresh';

// 商談Quick Actionの入口。業務画面は共通フォームに委譲する。
export default class SfaAcrossSampleIssue extends LightningElement {
    @api recordId;

    handleClose() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleSuccess() {
        this.dispatchEvent(new RefreshEvent());
        // 既存の新規発行と同じ画面更新方法を維持する。
        setTimeout(() => {
            window.location.reload();
        }, 500);
        this.handleClose();
    }
}