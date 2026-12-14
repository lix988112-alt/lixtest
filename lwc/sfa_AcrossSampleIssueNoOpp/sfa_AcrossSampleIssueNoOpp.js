import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { EnclosingTabId, setTabLabel, setTabIcon, closeTab } from 'lightning/platformWorkspaceApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { RefreshEvent } from 'lightning/refresh';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import initData from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.initData';
import getProductMasterInfo from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.getProductMasterInfo';
import getUserName from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.getUserName';
import getCaseDetail from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.getCaseDetail';
import save from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.save';
import resubmitReturnedCase from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.resubmitReturnedCase';

import deleteTemporaryFile from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.deleteTemporaryFile';
import cancelTemporaryFiles from '@salesforce/apex/SFA_AcrossSampleIssueNoOppController.cancelTemporaryFiles';
import LANG from '@salesforce/i18n/lang';
import LightningConfirm from 'lightning/confirm';

import AttachedDocuments from '@salesforce/label/c.SFA_ACR_AttachedDocuments';
import Back from '@salesforce/label/c.SFA_ACR_Back';
import Cancel from '@salesforce/label/c.SFA_ACR_Cancel';
import ConfirmInput from '@salesforce/label/c.SFA_ACR_ConfirmInput';
import Currency from '@salesforce/label/c.SFA_ACR_Currency';
import ProductCode from '@salesforce/label/c.SFA_ACR_ProductCode';
import RecipientCc1 from '@salesforce/label/c.SFA_ACR_RecipientCc1';
import RecipientCc2 from '@salesforce/label/c.SFA_ACR_RecipientCc2';
import RecipientCc3 from '@salesforce/label/c.SFA_ACR_RecipientCc3';
import RecipientCc4 from '@salesforce/label/c.SFA_ACR_RecipientCc4';
import RecipientCc5 from '@salesforce/label/c.SFA_ACR_RecipientCc5';
import RecipientCc6 from '@salesforce/label/c.SFA_ACR_RecipientCc6';
import RecipientCc7 from '@salesforce/label/c.SFA_ACR_RecipientCc7';
import RecipientTo from '@salesforce/label/c.SFA_ACR_RecipientTo';
import Reference from '@salesforce/label/c.SFA_ACR_Reference';
import Remarks from '@salesforce/label/c.SFA_ACR_Remarks';
import RequestedDeliveryDate from '@salesforce/label/c.SFA_ACR_RequestedDeliveryDate';
import RequestedQuantity from '@salesforce/label/c.SFA_ACR_RequestedQuantity';
import RequestedTransferPrice from '@salesforce/label/c.SFA_ACR_RequestedTransferPrice';
import Resubmission from '@salesforce/label/c.SFA_ACR_Resubmission';
import Returned from '@salesforce/label/c.SFA_ACR_Returned';
import SampleRequest from '@salesforce/label/c.SFA_ACR_SampleRequest';
import SampleRequestConfirmation from '@salesforce/label/c.SFA_ACR_SampleRequestConfirmation';
import SampleStatus from '@salesforce/label/c.SFA_ACR_SampleStatus';
import Submit from '@salesforce/label/c.SFA_ACR_Submit';
import RequestDetails from '@salesforce/label/c.SFA_ACR_RequestDetails';
import Recipient from '@salesforce/label/c.SFA_ACR_Recipient';
import NotUploaded from '@salesforce/label/c.SFA_ACR_NotUploaded';
import Success from '@salesforce/label/c.SFA_ACR_MSG_Success';
import Close from '@salesforce/label/c.SFA_ACR_Close';
import HQComment from '@salesforce/label/c.SFA_ACR_HQComment';
import ProductName from '@salesforce/label/c.SFA_ACR_ProductName';
import DeleteConfirmTitle from '@salesforce/label/c.SFA_ACR_DeleteConfirmTitle';
import DeleteConfirmMessage from '@salesforce/label/c.SFA_ACR_DeleteConfirmMessage';
const NoOppSampleRequest = '商談なしサンプル依頼発行';
const NoOppSalesCompanyInfo = '販売会社情報';
const NoOppSalesCompanyName = '販売会社名称';
const NoOppProductInfo = '製品情報';
const JA = LANG.startsWith('ja');
const UploadFiles = JA ? 'ファイルアップロード' : 'Upload files';
const DeleteFile = JA ? '削除' : 'Delete';
const FileError = JA ? '添付資料の処理に失敗しました。' : 'Failed to process the attachment.';
const NoOppNoSalesCompany = '選択可能な販売会社がありません。販売会社の設定を確認してください。';
const NoOppInvalidSalesCompany = '選択された販売会社は指定できません。';
const NoOppNavigationFailed = 'サンプル依頼は発行されましたが、参照画面への遷移に失敗しました。';

const ISSUE_TAB_NAME = 'SampleRequest';
const COMPONENT_NAME = 'c__sfa_AcrossSampleIssueNoOpp';
const SECTIONS = ['account', 'product', 'request', 'attachments', 'recipients'];
const RECIPIENT_FIELDS = ['toUserId', 'cc1UserId', 'cc2UserId', 'cc3UserId', 'cc4UserId', 'cc5UserId', 'cc6UserId', 'cc7UserId'];
const INPUT_FIELDS = ['accountId', 'accountName', 'productMasterId', 'productMasterName', 'productMasterCode',
    'requestPrice', 'sampleStatus', 'requestQty', 'requestDelvDate', 'currencyIsoCode', 'remarks',
    ...RECIPIENT_FIELDS, ...RECIPIENT_FIELDS.map(field => field.replace('Id', 'Name'))];

/** 商談なしサンプル依頼発行（SampleRequest__c・Case登録） */
export default class SfaAcrossSampleIssueNoOpp extends NavigationMixin(LightningElement) {
    label = { AttachedDocuments, Back, Cancel, ConfirmInput, Currency,
        ProductCode, RecipientCc1, RecipientCc2, RecipientCc3, RecipientCc4,
        RecipientCc5, RecipientCc6, RecipientCc7, RecipientTo, Reference,
        Remarks, RequestedDeliveryDate, RequestedQuantity, RequestedTransferPrice, Resubmission,
        Returned, SampleRequest, SampleRequestConfirmation, SampleStatus, Submit,
        RequestDetails, Recipient, NotUploaded, Success, Close,
        HQComment, ProductName, NoOppSampleRequest, NoOppSalesCompanyInfo, NoOppSalesCompanyName,
        NoOppProductInfo, UploadFiles, DeleteFile, DeleteConfirmTitle, DeleteConfirmMessage, NoOppNoSalesCompany, NoOppInvalidSalesCompany, NoOppNavigationFailed };

    _recordId;
    _pageRef;
    _tabId;
    _configuredTabId;
    _urlRecordId;
    _requestedMode = 'auto';
    _connected = false;
    _loadKey;
    _loadVersion = 0;
    _effectiveMode = 'create';
    _productSelectionVersion = 0;
    _recipientVersions = {};

    loading = true;
    loadFailed = false;
    isProcessing = false;
    pendingRequests = 0;
    errorMessage = '';
    step = 'input';
    historyDetail = {};
    activeInputSections = [...SECTIONS];
    activeConfirmSections = [...SECTIONS];

    accountId;
    accountName;
    salesCompanies = [];
    accountFilter;
    productMasterId;
    productMasterName;
    productMasterCode;
    requestPrice;
    sampleStatus;
    requestQty;
    requestDelvDate;
    currencyIsoCode = 'USD';
    remarks;
    currencyOptions = [];
    sampleStatusOptions = [];
    toUserId;
    toUserName;
    cc1UserId;
    cc1UserName;
    cc2UserId;
    cc2UserName;
    cc3UserId;
    cc3UserName;
    cc4UserId;
    cc4UserName;
    cc5UserId;
    cc5UserName;
    cc6UserId;
    cc6UserName;
    cc7UserId;
    cc7UserName;
    showRecipientPickers = true;
    uploadedFiles = [];
    uploadSessionId;
    removedDocumentIds = [];

    // 送信先候補は正式版と同じ条件を使用する。
    recipientUserFilter = {
        criteria: [
            { fieldPath: 'IsActive', operator: 'eq', value: true },
            { fieldPath: 'IsActive', operator: 'eq', value: false },
            { fieldPath: 'BatchExecuteFlg__c', operator: 'eq', value: true },
            { fieldPath: 'UserType__c', operator: 'ne', value: '社外ユーザ' },
            { fieldPath: 'UserType__c', operator: 'ne', value: 'External User' },
            { fieldPath: 'IsCommunityUser__c', operator: 'eq', value: false }
        ],
        filterLogic: '(1 OR (2 AND 3)) AND 4 AND 5 AND 6'
    };

    productMasterDisplayInfo = {
        primaryField: 'Name',
        additionalFields: ['ACROSS_HIN_CD__c'],
    };

    productMasterMatchingInfo = {
        primaryField: {
            fieldPath: 'Name',
            mode: 'contains',
        },
        additionalFields: [
            {
                fieldPath: 'ACROSS_HIN_CD__c',
                mode: 'contains',
            },
        ],
    };

    // 商談なし専用の暫定製品検索条件。確定後にApex側と併せて変更する。
    productMasterFilter = {
        criteria: [
            {
                fieldPath: 'ACROSS_ESCS_KBN__c',
                operator: 'eq',
                value: 'S'
            },
            {
                fieldPath: 'ConsolidatedCategory__c',
                operator: 'eq',
                value: 'DUKMHB'
            },
            {
                fieldPath: 'ConsolidatedCategory__c',
                operator: 'eq',
                value: 'PAIAAZ'
            }
        ],
        filterLogic: '1 AND (2 OR 3)'
    };

    // ===== 起動・画面初期化 =====

    @api get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value || null;
        this.scheduleLoad();
    }

    // メールからはURLアドレス指定可能なLWCを起動する。
    // 商談あり画面のURLパラメータは本コンポーネントでは処理しない。
    @wire(CurrentPageReference)
    wiredPageReference(pageRef) {
        this._pageRef = pageRef;
        if (this.isComponentPage) {
            this._urlRecordId = pageRef.state?.c__sampleRequestId || pageRef.state?.c__sampleCaseId || null;
            const mode = pageRef.state?.c__mode;
            this._requestedMode = ['view', 'resubmit', 'copy'].includes(mode) ? mode : 'auto';
        } else {
            this._urlRecordId = null;
            this._requestedMode = 'auto';
        }
        this.applyTabSettings();
        this.scheduleLoad();
    }

    // POCと同様に発行タブの名称・アイコンを設定する。
    // レコード画面のクイックアクションでは親タブを変更しない。
    @wire(EnclosingTabId)
    wiredTabId(tabId) {
        this._tabId = tabId;
        this.applyTabSettings();
    }

    get isIssueTab() {
        return this._pageRef?.type === 'standard__navItemPage'
            && this._pageRef.attributes?.apiName === ISSUE_TAB_NAME;
    }

    get isComponentPage() {
        const pageRef = this._pageRef;
        return pageRef?.type === 'standard__component'
            && String(pageRef.attributes?.componentName || '').toLowerCase() === COMPONENT_NAME.toLowerCase();
    }

    get isStandalonePage() {
        return this.isIssueTab || this.isComponentPage;
    }

    get pageWrapperClass() {
        return this.isStandalonePage ? 'page-wrapper' : '';
    }

    get panelClass() {
        return this.isStandalonePage ? 'sample-panel standalone-panel' : 'sample-panel';
    }

    async applyTabSettings() {
        const tabId = this._tabId;
        const isCopyPage = this.isComponentPage && this._pageRef.state?.c__mode === 'copy';
        if ((!this.isIssueTab && !isCopyPage) || !tabId || this._configuredTabId === tabId) return;
        this._configuredTabId = tabId;
        try {
            await setTabLabel(tabId, isCopyPage ? 'サンプル依頼コピー' : 'サンプル依頼発行');
            await setTabIcon(tabId, 'custom:custom13', { showTooltip: true });
        } catch (error) {
            // コンソールタブの設定失敗は依頼画面の初期化に影響させない。
            this._configuredTabId = null;
            console.error('タブの設定に失敗しました。', error);
        }
    }

    connectedCallback() {
        this._connected = true;
        this.scheduleLoad();
    }

    disconnectedCallback() {
        this._connected = false;
        this._loadVersion += 1;
        this._loadKey = null;
    }

    // recordIdとURLの設定順序に依存せず、対象が変わったときだけ読み込む。
    scheduleLoad() {
        Promise.resolve().then(() => {
            if (!this._connected) return;
            // URL起動時は明示されたモードとコピー元IDを優先する。
            // レコードアクションの自動判定でコピー指定を上書きしない。
            const recordId = this.isComponentPage ? this._urlRecordId : (this._recordId || null);
            const mode = this.isComponentPage ? this._requestedMode : 'auto';
            const key = `${recordId || 'create'}:${mode}`;
            if (key === this._loadKey) return;
            this._loadKey = key;
            this.load(recordId, mode);
        });
    }

    resetFormValues() {
        INPUT_FIELDS.forEach(field => { this[field] = null; });
        this.currencyIsoCode = 'USD';
        this.historyDetail = {};
        this.uploadedFiles = [];
        this.uploadSessionId = null;
        this.removedDocumentIds = [];
        this.errorMessage = '';
        this.activeInputSections = [...SECTIONS];
        this.activeConfirmSections = [...SECTIONS];
    }

    async load(recordId, mode) {
        const version = ++this._loadVersion;
        this.resetFormValues();
        this.loading = true;
        this.loadFailed = false;
        this.isProcessing = false;
        this.pendingRequests = 0;
        this._productSelectionVersion = 0;
        this._recipientVersions = {};
        this.salesCompanies = [];
        this.accountFilter = undefined;
        this.currencyOptions = [];
        this.sampleStatusOptions = [];
        this._effectiveMode = recordId ? 'view' : 'create';
        this.step = recordId ? 'confirm' : 'input';

        try {
            if (mode === 'copy' && !recordId) {
                throw new Error('コピー元のサンプル依頼を指定してください。');
            }
            const [initial, detail] = await Promise.all([
                initData(),
                recordId ? getCaseDetail({ recordId }) : Promise.resolve(null)
            ]);
            if (!this.isCurrentVersion(version)) return;

            this.uploadSessionId = initial.uploadSessionId;
            this.salesCompanies = initial.salesCompanies || [];
            const companyIds = this.salesCompanies.map(item => item.accountId);
            // 候補が0件の場合はピッカーを無効化し、全Account検索へのフォールバックを防ぐ。
            this.accountFilter = companyIds.length ? {
                criteria: [{ fieldPath: 'Id', operator: 'in', value: companyIds }]
            } : undefined;
            this.currencyOptions = (initial.currencyOptions || []).map(value => ({ label: value, value }));
            this.sampleStatusOptions = initial.sampleStatusOptions || [];
            this.currencyIsoCode = this.resolveDefaultCurrency('USD');

            if (detail) {
                this.applyCaseDetail(detail, mode);
            }
            if (!this.isViewMode && !companyIds.length) {
                this.errorMessage = NoOppNoSalesCompany;
            }
        } catch (error) {
            if (!this.isCurrentVersion(version)) return;
            this.loadFailed = true;
            this.errorMessage = this.getErrorMessage(error, '画面の初期化に失敗しました。');
        } finally {
            if (this.isCurrentVersion(version)) this.loading = false;
        }
    }

    isCurrentVersion(version) {
        return this._connected && version === this._loadVersion;
    }

    applyCaseDetail(detail, mode) {
        INPUT_FIELDS.forEach(field => { this[field] = detail[field] ?? null; });
        // コピーは新規発行扱いとし、元レコードの状態・添付資料は引き継がない。
        if (mode === 'copy') {
            this.historyDetail = { sampleRequestId: detail.sampleRequestId, sampleRequestName: detail.sampleRequestName };
            this.uploadedFiles = [];
            this._effectiveMode = 'copy';
            this.step = 'input';
            if (!this.salesCompanies.some(item => item.accountId === this.accountId)) {
                this.accountId = null;
                this.accountName = null;
            }
            return;
        }
        this.historyDetail = detail;
        this.uploadedFiles = (detail.uploadedFiles || []).map(file => ({
            ...file, temporary: false, downloadUrl: `/sfc/servlet.shepherd/document/download/${file.documentId}`
        }));
        // 差戻し・非CANCEL・再発行資格をサーバで判定した結果を使用する。
        this._effectiveMode = mode !== 'view' && detail.canResubmit === true ? 'resubmit' : 'view';
        this.step = this.isViewMode ? 'confirm' : 'input';
        if (mode === 'resubmit' && this.isViewMode) {
            this.showToast('warning', 'Caseの状態が変更されたため、参照専用で表示します。', 'warning');
        }
    }

    // ===== 画面モード・活性制御 =====

    get isCreateMode() {
        return this._effectiveMode === 'create' || this.isCopyMode;
    }

    get isCopyMode() {
        return this._effectiveMode === 'copy';
    }

    get isViewMode() {
        return this._effectiveMode === 'view';
    }

    get isInputStep() {
        return this.step === 'input' && !this.loading && !this.loadFailed;
    }

    get isConfirmStep() {
        return this.step === 'confirm' && !this.loading && !this.loadFailed;
    }

    get busy() {
        return this.loading || this.isProcessing || this.pendingRequests > 0;
    }

    get mutationDisabled() {
        return this.loading || this.isProcessing || this.isViewMode;
    }

    get accountPickerDisabled() {
        return this.mutationDisabled || !this.salesCompanies.length;
    }

    get executeDisabled() {
        return this.busy || !!this.errorMessage;
    }

    get saveDisabled() {
        return this.busy || this.loadFailed || !this.salesCompanies.length;
    }

    get showConfirmActions() {
        return this.isConfirmStep && !this.isViewMode;
    }

    get showCloseOnly() {
        return this.isViewMode || this.loadFailed;
    }

    get executeLabel() {
        return this.isCreateMode ? Submit : Resubmission;
    }

    get panelHeader() {
        if (this.isCopyMode) return `${NoOppSampleRequest}（コピー）${this.step === 'confirm' ? ` - ${SampleRequestConfirmation}` : ''}`;
        if (this.isViewMode) return `${NoOppSampleRequest} ${Reference}（${this.historyDetail.sampleRequestName || this.historyDetail.caseNumber || ''}）`;
        if (!this.isCreateMode) return `${NoOppSampleRequest} ${Returned} ${Resubmission}（${this.historyDetail.sampleRequestName || this.historyDetail.caseNumber || ''}）`;
        return this.step === 'confirm' ? `${NoOppSampleRequest} - ${SampleRequestConfirmation}` : NoOppSampleRequest;
    }

    get showGlobalSpinner() {
        return this.loading || this.isProcessing;
    }

    get showReturnReason() {
        return this.historyDetail.issueStatus === '差戻し' && !!this.historyDetail.returnReason;
    }

    get returnReason() {
        return this.historyDetail.returnReason;
    }

    get hasUploadedFiles() {
        return this.uploadedFiles.length > 0;
    }

    // ===== 添付資料（レコード未関連のSalesforce Files） =====

    get uploadDisabled() {
        return this.busy || this.isViewMode || !this.uploadSessionId;
    }

    handleUploadFinished(event) {
        if (!this.uploadSessionId || !this.isInputStep || this.isViewMode) return;
        const known = new Set(this.uploadedFiles.map(file => file.documentId));
        const files = (event.detail.files || []).filter(file => file.documentId && !known.has(file.documentId));
        this.uploadedFiles = [...this.uploadedFiles, ...files.map(file => ({
            documentId: file.documentId,
            name: file.name,
            temporary: true,
            removable: true,
            downloadUrl: `/sfc/servlet.shepherd/document/download/${file.documentId}`
        }))];
    }

    async handleRemoveFile(event) {
        if (this.busy || !this.isInputStep || this.isViewMode) return;
        const documentId = event.currentTarget.dataset.id;
        if (!this.uploadedFiles.some(item => item.documentId === documentId && item.removable)) return;
        const version = this._loadVersion;

        // 商談ありと同じ削除確認ダイアログを表示する。
        let confirmed;
        try {
            confirmed = await LightningConfirm.open({
                message: this.label.DeleteConfirmMessage,
                label: this.label.DeleteConfirmTitle,
                theme: 'warning'
            });
        } catch (error) {
            if (this.isCurrentVersion(version)) this.showToast('error', this.getErrorMessage(error, FileError), 'error');
            return;
        }

        // キャンセル時は削除せず、確認中に画面状態が変化した場合も処理しない。
        if (!confirmed || !this.isCurrentVersion(version) || this.busy || !this.isInputStep || this.isViewMode) return;
        const file = this.uploadedFiles.find(item => item.documentId === documentId);
        if (!file?.removable) return;

        // OK押下後にのみローディングを表示する。
        this.isProcessing = true;
        try {
            if (file.temporary) {
                await deleteTemporaryFile({ uploadSessionId: this.uploadSessionId, documentId });
            } else {
                // 再発行確定までは既存Caseの関連を変更しない。
                this.removedDocumentIds = [...this.removedDocumentIds, documentId];
            }
            if (this.isCurrentVersion(version)) {
                this.uploadedFiles = this.uploadedFiles.filter(item => item.documentId !== documentId);
            }
        } catch (error) {
            if (this.isCurrentVersion(version)) this.showToast('error', this.getErrorMessage(error, FileError), 'error');
        } finally {
            if (this.isCurrentVersion(version)) this.isProcessing = false;
        }
    }

    // ===== 販売会社・製品 =====

    resolveDefaultCurrency(value) {
        return this.currencyOptions.some(item => item.value === value)
            ? value : this.currencyOptions[0]?.value || null;
    }

    handleAccountChange(event) {
        if (this.mutationDisabled) return;
        const accountId = event.detail.recordId || null;
        const option = this.salesCompanies.find(item => item.accountId === accountId);
        if (accountId && !option) {
            this.accountId = null;
            this.accountName = null;
            this.currencyIsoCode = this.resolveDefaultCurrency('USD');
            this.showToast('error', NoOppInvalidSalesCompany, 'error');
            return;
        }
        const changed = this.accountId !== accountId;
        this.accountId = accountId;
        this.accountName = option?.accountName || null;
        // 販売会社変更時のみ初期通貨を再設定する。手入力された価格は保持する。
        if (changed) this.currencyIsoCode = this.resolveDefaultCurrency(option?.currencyIsoCode || 'USD');
        this.errorMessage = '';
    }

    // 製品変更時も正式版と同様に希望仕切価格を保持する。
    async handleProductMasterChange(event) {
        if (this.mutationDisabled) return;
        const productMasterId = event.detail.recordId || null;
        const version = this._loadVersion;
        const selectionVersion = ++this._productSelectionVersion;
        this.productMasterId = productMasterId;
        this.productMasterName = null;
        this.productMasterCode = null;
        this.errorMessage = '';
        if (!productMasterId) return;

        this.pendingRequests += 1;
        try {
            const info = await getProductMasterInfo({ productMasterId });
            if (!this.isCurrentVersion(version) || selectionVersion !== this._productSelectionVersion) return;
            this.productMasterName = info?.productMasterName || null;
            this.productMasterCode = info?.productMasterCode || null;
        } catch (error) {
            if (!this.isCurrentVersion(version) || selectionVersion !== this._productSelectionVersion) return;
            this.productMasterId = null;
            this.showToast('error', this.getErrorMessage(error, '製品情報の取得に失敗しました。'), 'error');
        } finally {
            if (this.isCurrentVersion(version)) this.pendingRequests -= 1;
        }
    }

    handleRequestPriceChange(event) {
        if (this.mutationDisabled) return;
        this.requestPrice = event.target.value === '' || event.target.value == null
            ? null : Number(event.target.value);
    }

    // ===== 依頼内容・送信先（正式版と同一の入力イベント） =====

    handleSampleStatusChange(event) {
        this.sampleStatus = event.detail.value;
    }

    handleRequestQtyChange(event) {
        this.requestQty = event.target.value;
    }

    handleRemarksChange(event) {
        this.remarks = event.target.value;
    }

    handleCurrencyChange(event) {
        this.currencyIsoCode = event.detail.value;
    }

    handleRequestDate(event) {
        this.requestDelvDate = event.target.value;
    }

    get sampleStatusDisplay() {
        const option = this.sampleStatusOptions.find((item) => item.value === this.sampleStatus);
        return option ? option.label : this.sampleStatus;
    }

    handleToUserChange(event) {
        this.updateRecipient('toUserId', event.detail.recordId);
    }

    handleCcUserChange(event) {
        this.updateRecipient(event.target.dataset.field, event.detail.recordId);
    }

    // 最新選択に対するユーザ名だけを反映する。
    async updateRecipient(field, userId) {
        if (this.mutationDisabled || !RECIPIENT_FIELDS.includes(field)) return;
        const version = this._loadVersion;
        const selectionVersion = (this._recipientVersions[field] || 0) + 1;
        this._recipientVersions[field] = selectionVersion;
        const nameField = field.replace('Id', 'Name');
        this[field] = userId || null;
        this[nameField] = null;
        if (!userId) return;
        this.pendingRequests += 1;
        try {
            const name = await getUserName({ userId });
            if (this.isCurrentVersion(version) && this._recipientVersions[field] === selectionVersion) {
                this[nameField] = name;
            }
        } catch (error) {
            if (this.isCurrentVersion(version) && this._recipientVersions[field] === selectionVersion) {
                this[field] = null;
                this.showToast('error', this.getErrorMessage(error, '送信先情報の取得に失敗しました。送信先を選択し直してください。'), 'error');
            }
        } finally {
            if (this.isCurrentVersion(version)) this.pendingRequests -= 1;
        }
    }

    get toUserDisplay() {
        return this.toUserName || '';
    }

    get cc1UserDisplay() {
        return this.cc1UserName;
    }

    get cc2UserDisplay() {
        return this.cc2UserName;
    }

    get cc3UserDisplay() {
        return this.cc3UserName;
    }

    get cc4UserDisplay() {
        return this.cc4UserName;
    }

    get cc5UserDisplay() {
        return this.cc5UserName;
    }

    get cc6UserDisplay() {
        return this.cc6UserName;
    }

    get cc7UserDisplay() {
        return this.cc7UserName;
    }

    // ===== 入力チェック・新規発行・再発行 =====

    handleInputComplete() {
        if (this.isViewMode || this.busy || this.loadFailed || !this.salesCompanies.length) return;
        this.errorMessage = '';
        const inputs = this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-record-picker, lightning-textarea'
        );
        let firstInvalidField = null;
        for (const input of inputs) {
            if (input.reportValidity && !input.reportValidity() && !firstInvalidField) firstInvalidField = input;
        }
        if (firstInvalidField) {
            // 閉じているSection内の入力エラーもユーザが確認できるよう全Sectionを展開する。
            this.activeInputSections = [...SECTIONS];
            requestAnimationFrame(() => {
                if (!this._connected || !this.isInputStep || !firstInvalidField.isConnected) return;
                firstInvalidField.scrollIntoView({ block: 'center', behavior: 'auto' });
                if (typeof firstInvalidField.focus === 'function') firstInvalidField.focus();
            });
            return;
        }
        // 添付資料は任意。資料種別のチェックは行わない。
        this.activeConfirmSections = [...SECTIONS];
        this.step = 'confirm';
    }

    handleBackToInput() {
        if (!this.busy && !this.isViewMode) {
            this.errorMessage = '';
            this.activeInputSections = [...SECTIONS];
            this.step = 'input';
        }
    }

    handleExecute() {
        this.save();
    }

    buildRequest() {
        const request = {
            uploadSessionId: this.uploadSessionId,
            temporaryDocumentIds: this.uploadedFiles.filter(file => file.temporary).map(file => file.documentId),
            removedDocumentIds: this.removedDocumentIds,
            accountId: this.accountId,
            productMasterId: this.productMasterId,
            requestPrice: this.requestPrice ?? null,
            sampleStatus: this.sampleStatus,
            requestQty: this.requestQty === '' || this.requestQty == null ? null : Number(this.requestQty),
            remarks: this.remarks,
            requestDelvDate: this.requestDelvDate || null,
            currencyIsoCode: this.currencyIsoCode,
            toUserId: this.toUserId,
            cc1UserId: this.cc1UserId,
            cc2UserId: this.cc2UserId,
            cc3UserId: this.cc3UserId,
            cc4UserId: this.cc4UserId,
            cc5UserId: this.cc5UserId,
            cc6UserId: this.cc6UserId,
            cc7UserId: this.cc7UserId
        };
        if (!this.isCreateMode) {
            request.sampleRequestId = this.historyDetail.sampleRequestId;
            request.targetCaseId = this.historyDetail.caseId;
        }
        return request;
    }

    async save() {
        if (this.isViewMode || !this.isConfirmStep || this.executeDisabled) return;
        const version = this._loadVersion;
        const createMode = this.isCreateMode;
        const copyMode = this.isCopyMode;
        this.isProcessing = true;
        this.errorMessage = '';
        let result;
        try {
            const requestJson = JSON.stringify(this.buildRequest());
            result = createMode ? await save({ requestJson }) : await resubmitReturnedCase({ requestJson });
        } catch (error) {
            if (!this.isCurrentVersion(version)) return;
            this.errorMessage = this.getErrorMessage(error, '実行時にエラーが発生しました。');
            this.showToast('error', this.errorMessage, 'error');
        } finally {
            if (this.isCurrentVersion(version)) this.isProcessing = false;
        }
        if (!result || !this.isCurrentVersion(version)) return;

        this.uploadedFiles = this.uploadedFiles.map(file => ({ ...file, temporary: false }));
        this.removedDocumentIds = [];
        this.uploadSessionId = result.uploadSessionId;
        this.showToast(Success, result.message, 'success');
        // 保存成功後の画面遷移エラーを保存エラーとして扱わない。
        if (this._recordId && !this.isStandalonePage) {
            this._effectiveMode = 'view';
            this.step = 'confirm';
            this.historyDetail = { ...this.historyDetail, issueStatus: '発行済' };
            try {
                await notifyRecordUpdateAvailable([
                    { recordId: result.sampleRequestId }, { recordId: result.caseId }
                ]);
            } catch (refreshError) {
                console.error('Failed to refresh the records after resubmission.', refreshError);
            }
            this.dispatchEvent(new RefreshEvent());
            this.dispatchEvent(new CloseActionScreenEvent());
            if (this._recordId !== result.sampleRequestId) {
                this.navigateToDetail(result.sampleRequestId, true);
            }
            return;
        }

        // コピー発行後は二重登録を防ぐため参照状態とし、新規作成したヘッダへ遷移する。
        if (copyMode) {
            this._effectiveMode = 'view';
            this.step = 'confirm';
            this.historyDetail = { sampleRequestId: result.sampleRequestId, sampleRequestName: result.sampleRequestName,
                caseId: result.caseId, issueStatus: '発行済' };
        }
        // Consoleで元の新規発行タブが再利用されても入力画面から開始する。
        else if (createMode) {
            this.resetFormValues();
            this.uploadSessionId = result.uploadSessionId;
            this.currencyIsoCode = this.resolveDefaultCurrency('USD');
            this.step = 'input';
        } else {
            this._effectiveMode = 'view';
            this.step = 'confirm';
            this.historyDetail = { ...this.historyDetail, issueStatus: '発行済' };
        }
        try {
            this.navigateToDetail(result.sampleRequestId, copyMode || !createMode);
        } catch (navigationError) {
            console.error('Failed to navigate to the issued SampleRequest.', navigationError);
            this.showToast('warning', NoOppNavigationFailed, 'warning');
        }
    }

    // 発行・再発行後はSFA側のサンプル依頼詳細画面へ遷移する。
    navigateToDetail(sampleRequestId, replace) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: sampleRequestId,
                objectApiName: 'SampleRequest__c',
                actionName: 'view'
            }
        }, replace);
    }

    // 一時添付ファイルを削除した後、起動元に応じて画面を閉じる。
    // Console以外では既存の画面遷移・初期化処理を行う。
    async close() {
        if (this.busy) return;
        const version = this._loadVersion;
        const tabId = this.isStandalonePage ? this._tabId : null;
        this.isProcessing = true;
        try {
            if (!this.isViewMode && this.uploadSessionId) {
                try {
                    await cancelTemporaryFiles({ uploadSessionId: this.uploadSessionId });
                } catch (error) {
                    // 削除に失敗した場合は画面を閉じず、再試行できるようにする。
                    if (this.isCurrentVersion(version)) this.showToast('error', this.getErrorMessage(error, FileError), 'error');
                    return;
                }
                if (!this.isCurrentVersion(version)) return;
                // タブを閉じられない場合も削除済みの一時ファイルを表示しない。
                this.uploadedFiles = this.uploadedFiles.filter(file => !file.temporary);
            }
            if (!this.isCurrentVersion(version)) return;

            if (tabId && this.isStandalonePage && this._tabId === tabId) {
                // フォーカス中のタブではなく、本画面を表示しているタブを閉じる。
                await closeTab(tabId);
                return;
            }
            if (this._recordId && !this.isStandalonePage) {
                this.dispatchEvent(new CloseActionScreenEvent());
            } else if (this._requestedMode === 'copy' && this.historyDetail.sampleRequestId) {
                this.navigateToDetail(this.historyDetail.sampleRequestId, true);
            } else if (this._urlRecordId) {
                this[NavigationMixin.Navigate]({
                    type: 'standard__component', attributes: { componentName: COMPONENT_NAME }
                }, true);
            } else {
                this._loadKey = null;
                this.scheduleLoad();
            }
        } catch (error) {
            if (this.isCurrentVersion(version)) {
                console.error('Failed to close the Sample Request screen.', error);
                this.showToast('error', JA ? '画面を閉じることができませんでした。再度お試しください。'
                    : 'Failed to close the screen. Please try again.', 'error');
            }
        } finally {
            if (this.isCurrentVersion(version)) this.isProcessing = false;
        }
    }

    // ===== 共通表示処理 =====

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    getErrorMessage(error, defaultMessage) {
        if (error?.body?.message) {
            return error.body.message;
        }

        if (error?.body?.pageErrors?.length > 0) {
            return error.body.pageErrors[0].message;
        }

        if (error?.body?.fieldErrors) {
            const fieldErrors = error.body.fieldErrors;
            const messages = [];

            Object.keys(fieldErrors).forEach((fieldName) => {
                fieldErrors[fieldName].forEach((err) => {
                    messages.push(err.message);
                });
            });

            if (messages.length > 0) {
                return messages.join('\n');
            }
        }

        if (error?.message) {
            return error.message;
        }

        return defaultMessage;
    }
}
