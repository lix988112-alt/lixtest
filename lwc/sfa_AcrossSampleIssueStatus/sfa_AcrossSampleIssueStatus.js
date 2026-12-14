import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from 'lightning/refresh';
import { refreshApex } from '@salesforce/apex';
import getIssueHistory from '@salesforce/apex/SFA_AcrossSampleIssueController.getIssueHistory';
import canReissueSampleRequest from '@salesforce/apex/SFA_AcrossSampleIssueController.canReissueSampleRequest';

import Currency from '@salesforce/label/c.SFA_ACR_Currency';
import FinalAccountName from '@salesforce/label/c.SFA_ACR_FinalAccountName';
import RouteAccountName from '@salesforce/label/c.SFA_ACR_RouteAccountName';
import ProductName from '@salesforce/label/c.SFA_ACR_ProductName';
import ShipmentQuantity from '@salesforce/label/c.SFA_ACR_ShipmentQuantity';
import ShipmentDate from '@salesforce/label/c.SFA_ACR_ShipmentDate';
import AgreedPrice from '@salesforce/label/c.SFA_ACR_AgreedPrice';
import Reference from '@salesforce/label/c.SFA_ACR_Reference';
import Resubmission from '@salesforce/label/c.SFA_ACR_Resubmission';
import Returned from '@salesforce/label/c.SFA_ACR_Returned';
import SampleRequest from '@salesforce/label/c.SFA_ACR_SampleRequest';
import SampleRequestStatus from '@salesforce/label/c.SFA_ACR_SampleRequestStatus';
import Submitted from '@salesforce/label/c.SFA_ACR_Submitted';
import Close from '@salesforce/label/c.SFA_ACR_Close';
import Copy from '@salesforce/label/c.SFA_ACR_Copy';

export default class sfaAcrossSampleIssueStatus extends NavigationMixin(
    LightningElement,
) {
    label = { Currency, FinalAccountName,RouteAccountName, ProductName, ShipmentQuantity, ShipmentDate, AgreedPrice
        , Reference, Resubmission, Returned, SampleRequest, SampleRequestStatus, Submitted, Close, Copy };
    @api recordId;
    historyRows = [];
    loading = true;
    refreshing = false;
    errorMessage = '';
    wiredHistoryResult;
    modalOpen = false;
    selectedCaseId;
    formMode = 'view';
    formBusy = false;
    deepLinkCaseId;
    deepLinkHandledId;
    openedFromEmail = false;
    historyLoaded = false;
    reissuePermissionLoaded = false;
    canReissue = false;

    // 再発行・コピーの表示権限を取得する。取得失敗時は非表示とする。
    @wire(canReissueSampleRequest)
    wiredReissuePermission({ data, error }) {
        if (data !== undefined) {
            this.canReissue = data === true;
            this.reissuePermissionLoaded = true;
        } else if (error) {
            this.canReissue = false;
            this.reissuePermissionLoaded = true;
        }
        this.tryOpenEmailReissue();
    }

    // メールURLの c__sampleCaseId を取得し、差戻しは再発行、CANCELは参照画面を起動する。
    @wire(CurrentPageReference)
    wiredPageReference(pageRef) {
        const caseId = pageRef?.state?.c__sampleCaseId;
        this.deepLinkCaseId = caseId || null;
        if (!caseId) this.deepLinkHandledId = null;
        this.tryOpenEmailReissue();
    }

    // 状況取得とURLパラメータの両方が揃った時に一度だけ起動する。
    tryOpenEmailReissue() {
        if (!this.recordId || !this.historyLoaded || !this.reissuePermissionLoaded ||
            !this.deepLinkCaseId || this.deepLinkCaseId === this.deepLinkHandledId) return;
        const target = this.historyRows.find((row) => row.caseId?.substring(0, 15) === this.deepLinkCaseId?.substring(0, 15));
        this.deepLinkHandledId = this.deepLinkCaseId;
        if (!target) {
            this.showToast('warning', 'The specified Sample Request Case could not be found.', 'warning');
            return;
        }
        // キャンセル済みCaseは参照のみ。差戻しはこれまで通り再発行画面を開く。
        if (target.status !== 'CANCEL' && !target.canResubmit) {
            this.showToast('warning', 'The specified returned Case could not be found or is not eligible for resubmission.', 'warning');
            return;
        }
        // 再発行資格がないユーザはメールリンクからでも参照画面のみ開く。
        this.openDetail(target.caseId, target.status !== 'CANCEL' && target.canResubmit && this.canReissue);
        this.openedFromEmail = true;
    }

    // メールリンクから開いた場合のみ、閉じた後の自動再表示を防止する。
    clearEmailLink() {
        if (!this.openedFromEmail) return;
        this.openedFromEmail = false;
        this.deepLinkCaseId = null;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: this.recordId, objectApiName: 'Opportunity', actionName: 'view' },
        }, true);
    }

    // refreshApexで確実にサーバから再取得できるよう、状況一覧はwireで保持する。
    @wire(getIssueHistory, { opportunityId: '$recordId' })
    wiredHistory(result) {
        this.wiredHistoryResult = result;
        const { data, error } = result;
        if (data) {
            this.historyRows = data.map((row) => ({
                ...row,
                issueStatusLabel: row.status === 'CANCEL' ? 'CANCEL' : row.issueStatus === '差戻し' ? Returned : row.issueStatus === '発行済' ? Submitted : row.issueStatus,
                statusClass: row.canResubmit
                    ? 'slds-badge status-returned'
                    : 'slds-badge status-issued',
            }));
            this.errorMessage = '';
            this.historyLoaded = true;
            this.tryOpenEmailReissue();
        } else if (error) {
            this.historyRows = [];
            this.historyLoaded = false;
            this.errorMessage = this.getErrorMessage(
                error,
                'Failed to retrieve the sample request status.',
            );
        }
        this.loading = false;
    }

    async handleRefresh() {
        if (!this.wiredHistoryResult || this.refreshing) {
            return;
        }
        this.refreshing = true;
        try {
            await refreshApex(this.wiredHistoryResult);
        } catch (error) {
            this.showToast(
                'エラー',
                this.getErrorMessage(error, 'Failed to refresh the sample request status'),
                'error',
            );
        } finally {
            this.refreshing = false;
        }
    }

    handleView(event) {
        this.openDetail(event.currentTarget.dataset.id, false);
    }

    handleResubmit(event) {
        const caseId = event.currentTarget.dataset.id;
        if (!this.canReissue || !this.historyRows.some(row => row.caseId === caseId && row.canResubmit)) return;
        this.openDetail(caseId, true);
    }

    // 発行済みの依頼をコピーし、共通フォームを新規発行モードで開く。
    handleCopy(event) {
        const caseId = event.currentTarget.dataset.id;
        if (this.modalOpen || !this.canReissue || !this.historyRows.some(row => row.caseId === caseId)) return;
        this.selectedCaseId = caseId;
        this.formMode = 'copy';
        this.formBusy = false;
        this.modalOpen = true;
    }

    openDetail(caseId, editMode) {
        this.selectedCaseId = caseId;
        this.formMode = editMode ? 'resubmit' : 'view';
        this.formBusy = false;
        this.modalOpen = true;
    }

    handleBusyChange(event) {
        this.formBusy = event.detail.busy;
    }

    closeModal() {
        if (this.formBusy) return;
        this.modalOpen = false;
        this.selectedCaseId = null;
        this.clearEmailLink();
    }

    async handleSuccess() {
        this.modalOpen = false;
        this.selectedCaseId = null;
        this.formBusy = false;
        this.clearEmailLink();
        await this.handleRefresh();
        this.dispatchEvent(new RefreshEvent());
    }

    navigateToCase(event) {
        const caseId = event.currentTarget.dataset.id;
        // ACROSS利用資格のないユーザはケース画面へ遷移させない。
        if (!this.historyRows.some((row) => row.caseId === caseId && row.canOpenAcrossCase === true)) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: caseId,
                objectApiName: 'Case',
                actionName: 'view',
            },
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    getErrorMessage(error, defaultMessage) {
        return error?.body?.message || error?.message || defaultMessage;
    }

    get hasHistory() {
        return this.historyRows.length > 0;
    }

    // 再発行はCaseの状態とユーザ権限、コピーはユーザ権限のみで表示する。
    get displayHistoryRows() {
        return this.historyRows.map(row => ({
            ...row,
            showResubmit: row.canResubmit === true && this.canReissue,
            showCopy: this.canReissue
        }));
    }

    get cardTitle() {
        return `${SampleRequestStatus}（${this.historyRows.length}）`;
    }

    get modalTitle() {
        if (this.formMode === 'copy') return `${SampleRequest}（${Copy}）`;
        return this.formMode === 'resubmit'
            ? `${SampleRequest} ${Returned} ${Resubmission}`
            : `${SampleRequest} ${Reference}`;
    }
}