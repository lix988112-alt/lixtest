import { LightningElement, api } from 'lwc';
import initData from '@salesforce/apex/SFA_AcrossSampleIssueController.initData';
import save from '@salesforce/apex/SFA_AcrossSampleIssueController.save';
import getProductMasterInfo from '@salesforce/apex/SFA_AcrossSampleIssueController.getProductMasterInfo';
import updateUploadedFileType from '@salesforce/apex/SFA_AcrossSampleIssueController.updateUploadedFileType';
import deleteUploadedFile from '@salesforce/apex/SFA_AcrossSampleIssueController.deleteUploadedFile';
import getUserName from '@salesforce/apex/SFA_AcrossSampleIssueController.getUserName';
import getRouteCustomerInfo from '@salesforce/apex/SFA_AcrossSampleIssueController.getRouteCustomerInfo';
import getIssueHistoryDetail from '@salesforce/apex/SFA_AcrossSampleIssueController.getIssueHistoryDetail';
import LightningConfirm from 'lightning/confirm';
import resubmitReturnedCase from '@salesforce/apex/SFA_AcrossSampleIssueController.resubmitReturnedCase';
import updateHistoryFileType from '@salesforce/apex/SFA_AcrossSampleIssueController.updateHistoryFileType';
import deleteHistoryFile from '@salesforce/apex/SFA_AcrossSampleIssueController.deleteHistoryFile';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import LightningAlert from 'lightning/alert';

// Acrossサンプル発行クイックアクション用LWC
import AttachedDocuments from '@salesforce/label/c.SFA_ACR_AttachedDocuments';
import Back from '@salesforce/label/c.SFA_ACR_Back';
import Cancel from '@salesforce/label/c.SFA_ACR_Cancel';
import ConfirmInput from '@salesforce/label/c.SFA_ACR_ConfirmInput';
import Currency from '@salesforce/label/c.SFA_ACR_Currency';
import DocumentType from '@salesforce/label/c.SFA_ACR_DocumentType';
import FileName from '@salesforce/label/c.SFA_ACR_FileName';
import FileUpload from '@salesforce/label/c.SFA_ACR_FileUpload';
import FinalAccountAddress from '@salesforce/label/c.SFA_ACR_FinalAccountAddress';
import FinalAccountCountryRegion from '@salesforce/label/c.SFA_ACR_FinalAccountCountryRegion';
import FinalAccountExactsNumber from '@salesforce/label/c.SFA_ACR_FinalAccountExactsNumber';
import FinalAccountName from '@salesforce/label/c.SFA_ACR_FinalAccountName';
import Other from '@salesforce/label/c.SFA_ACR_Other';
import Product from '@salesforce/label/c.SFA_ACR_Product';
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
import RouteAccountAddress from '@salesforce/label/c.SFA_ACR_RouteAccountAddress';
import RouteAccountCountryRegion from '@salesforce/label/c.SFA_ACR_RouteAccountCountryRegion';
import RouteAccountExactsNumber from '@salesforce/label/c.SFA_ACR_RouteAccountExactsNumber';
import RouteAccountName from '@salesforce/label/c.SFA_ACR_RouteAccountName';
import SWIRLetter from '@salesforce/label/c.SFA_ACR_SWIRLetter';
import SWIRProduct from '@salesforce/label/c.SFA_ACR_SWIRProduct';
import SalesAccountAddress from '@salesforce/label/c.SFA_ACR_SalesAccountAddress';
import SalesAccountCountryRegion from '@salesforce/label/c.SFA_ACR_SalesAccountCountryRegion';
import SalesAccountExactsNumber from '@salesforce/label/c.SFA_ACR_SalesAccountExactsNumber';
import SalesAccountName from '@salesforce/label/c.SFA_ACR_SalesAccountName';
import SampleRequest from '@salesforce/label/c.SFA_ACR_SampleRequest';
import SampleRequestConfirmation from '@salesforce/label/c.SFA_ACR_SampleRequestConfirmation';
import SampleRequestInput from '@salesforce/label/c.SFA_ACR_SampleRequestInput';
import SampleStatus from '@salesforce/label/c.SFA_ACR_SampleStatus';
import SelectedProductDetails from '@salesforce/label/c.SFA_ACR_SelectedProductDetails';
import SpaceLetter from '@salesforce/label/c.SFA_ACR_SpaceLetter';
import Submit from '@salesforce/label/c.SFA_ACR_Submit';
import TargetProduct from '@salesforce/label/c.SFA_ACR_TargetProduct';
import CustomerInformation from '@salesforce/label/c.SFA_ACR_CustomerInformation';
import RequestDetails from '@salesforce/label/c.SFA_ACR_RequestDetails';
import Recipient from '@salesforce/label/c.SFA_ACR_Recipient';
import NotUploaded from '@salesforce/label/c.SFA_ACR_NotUploaded';
import SwirLetterRequired from '@salesforce/label/c.SFA_ACR_MSG_SwirLetterRequired';
import NoOpportunityProducts from '@salesforce/label/c.SFA_ACR_MSG_NoOpportunityProducts';
import BCustomerWarning from '@salesforce/label/c.SFA_ACR_MSG_BCustomerWarning';
import ExactsExpired from '@salesforce/label/c.SFA_ACR_MSG_ExactsExpired';
import Success from '@salesforce/label/c.SFA_ACR_MSG_Success';
import FinalExactsMissing from '@salesforce/label/c.SFA_ACR_MSG_FinalExactsMissing';
import SalesExactsMissing from '@salesforce/label/c.SFA_ACR_MSG_SalesExactsMissing';
import RouteExactsMissing from '@salesforce/label/c.SFA_ACR_MSG_RouteExactsMissing';
import Delete from '@salesforce/label/c.SFA_ACR_Delete';
import DeleteConfirmTitle from '@salesforce/label/c.SFA_ACR_DeleteConfirmTitle';
import DeleteConfirmMessage from '@salesforce/label/c.SFA_ACR_DeleteConfirmMessage';
import Close from '@salesforce/label/c.SFA_ACR_Close';
import OpportunityProduct from '@salesforce/label/c.SFA_ACR_OpportunityProduct';
import SampleProductName from '@salesforce/label/c.SFA_ACR_SampleProductName';
import HQComment from '@salesforce/label/c.SFA_ACR_HQComment';
import Copy from '@salesforce/label/c.SFA_ACR_Copy';
import CopySourceProductInvalid from '@salesforce/label/c.SFA_ACR_MSG_CopySourceProductInvalid';

export default class SfaAcrossSampleForm extends LightningElement {
    label = { AttachedDocuments, Back, Cancel, ConfirmInput, Currency, DocumentType, FileName, FileUpload, FinalAccountAddress
        , FinalAccountCountryRegion, FinalAccountExactsNumber, FinalAccountName, Other, Product, ProductCode
        , RecipientCc1, RecipientCc2, RecipientCc3, RecipientCc4, RecipientCc5, RecipientCc6, RecipientCc7, RecipientTo
        , Reference, Remarks, RequestedDeliveryDate, RequestedQuantity, RequestedTransferPrice, Resubmission, Returned
        , RouteAccountAddress, RouteAccountCountryRegion, RouteAccountExactsNumber, RouteAccountName, SWIRLetter, SWIRProduct
        , SalesAccountAddress, SalesAccountCountryRegion, SalesAccountExactsNumber, SalesAccountName, SampleRequest
        , SampleRequestConfirmation, SampleRequestInput, SampleStatus, SelectedProductDetails, SpaceLetter, Submit, TargetProduct
        , CustomerInformation, RequestDetails, Recipient, NotUploaded, SwirLetterRequired, BCustomerWarning, ExactsExpired, Delete
        , Close, DeleteConfirmTitle, DeleteConfirmMessage, OpportunityProduct, SampleProductName, HQComment };
    loading = true; // ローディング表示制御
    isInitialized = false; // 初期読込正常終了フラグ
    errorMessage = ''; // エラーメッセージ保持用
    salesCompanyCode = null; // 担当販社コード
    requestDelvDate; // 希望納期
    sampleStatus; // サンプルステータス
    sampleStatusOptions = []; // サンプルステータス選択肢
    requestQty; // サンプル希望数量
    remarks; // 備考欄
    currencyIsoCode; // 通貨
    currencyOptions = []; // 通貨選択肢
    productRows = []; // 画面に表示する商談商品行一覧
    selectedRows = []; // 選択された商談商品ID一覧
    // 商品選択datatableの列定義
    columns = [
        { label: Product, fieldName: 'productName' },
    ];

    // アップロード資料の種別選択肢を定義する。
    fileTypeOptions = [
        { label: SWIRLetter, value: 'SWIR' },
        { label: SpaceLetter, value: 'SPACE' },
        { label: Other, value: 'OTHER' },
    ];

    toUserId; // To送信先ユーザID
    cc1UserId; // Cc1送信先ユーザID
    cc2UserId; // Cc2送信先ユーザID
    cc3UserId; // Cc3送信先ユーザID
    cc4UserId; // Cc4送信先ユーザID
    cc5UserId; // Cc5送信先ユーザID
    cc6UserId; // Cc6送信先ユーザID
    cc7UserId; // Cc7送信先ユーザID
    toUserName; // To送信先ユーザ表示名
    cc1UserName; // Cc1送信先ユーザ表示名
    cc2UserName; // Cc2送信先ユーザ表示名
    cc3UserName; // Cc3送信先ユーザ表示名
    cc4UserName; // Cc4送信先ユーザ表示名
    cc5UserName; // Cc5送信先ユーザ表示名
    cc6UserName; // Cc6送信先ユーザ表示名
    cc7UserName; // Cc7送信先ユーザ表示名
    custInfo = {}; // 顧客審査情報
    showRecipientPickers = true; // 送信先record-picker再描画制御
    uploadedFileIds = []; // アップロード済みファイルID一覧
    uploadedFiles = []; // アップロード済みファイル
    _existingHistoryDocumentIds = new Set(); // 画面表示前からCaseにあるファイル
    _newHistoryDocumentIds = new Set(); // 今回の再発行画面でアップロードしたファイル
    step = 'input'; // 入力ステップ/確認ステップの表示制御
    isProcessing = false; // 保存処理中の二重実行防止フラグ

    // 入力画面の全Accordion Section名
    allInputSectionNames = ['products', 'productMasters', 'attachments', 'customer', 'request', 'recipients',];

    // 初期表示時は全Sectionを展開
    activeInputSections = [...this.allInputSectionNames];

    // 確認画面も入力画面と同じSection構成で全展開する
    activeConfirmSections = [...this.allInputSectionNames];

    // 非同期取得後に追加されるSectionにも初期展開状態を適用する。
    _pendingAccordionExpansion = true;

    // 親からのプロパティ設定順に依存せず、組合せが変わった時だけ初期化する。
    _mode = 'create';
    _opportunityId;
    _caseId;
    _connected = false;
    _loadKey;
    _loadVersion = 0;
    _effectiveMode = 'create';
    historyDetail = {};
    pendingRequests = 0;
    pendingAttachmentRequests = 0; // 添付操作のみの実行中件数

    // 送信先候補は有効ユーザまたはバッチ実行対象の無効ユーザとし、社外・コミュニティユーザを除外する。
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

    // 代理店の検索対象は代理店フラグが有効、かつ削除対象外のAccountとする。
    routeAccountFilter = {
        criteria: [
            { fieldPath: 'AgencyCustomerFlag__c', operator: 'eq', value: true },
            { fieldPath: 'IsDelete__c', operator: 'eq', value: false }
        ],
        filterLogic: '1 AND 2'
    };

    // 製品マスタのレコードピッカーに表示する項目を指定する。
    productMasterDisplayInfo = {
        primaryField: 'Name',
        additionalFields: ['ACROSS_HIN_CD__c'],
    };

    // 製品マスタ検索時の照合対象と部分一致検索を指定する。(あいまい検索)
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

    // 製品マスタの候補をESCS区分および統合カテゴリで絞り込む。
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

    // ===== ライフサイクル・公開プロパティ =====

    // 画面モードの変更を検知し、必要に応じて初期データを再取得する。
    @api get mode() {
        return this._mode;
    }
    set mode(value) {
        this._mode = value;
        this.scheduleLoad();
    }

    // 対象商談IDの変更に応じて画面を再初期化する。
    @api get opportunityId() {
        return this._opportunityId;
    }
    set opportunityId(value) {
        this._opportunityId = value;
        this.scheduleLoad();
    }

    // 参照／再発行対象Caseの変更を検知する。
    @api get caseId() {
        return this._caseId;
    }
    set caseId(value) {
        this._caseId = value;
        this.scheduleLoad();
    }

    // コンポーネント表示開始時に初期読込を予約する。
    connectedCallback() {
        this._connected = true;
        this.scheduleLoad();
    }

    // 画面終了後に到着する非同期応答を無効化する。
    disconnectedCallback() {
        this._connected = false;
        this._loadVersion += 1;
        this._loadKey = null;
    }

    // 初期読込完了後、現在の画面ステップに応じてAccordionを再展開する。
    renderedCallback() {
        if (!this._connected || this.loading || !this._pendingAccordionExpansion) return;
        this._pendingAccordionExpansion = false;
        const step = this.step;
        const version = this._loadVersion;
        if (step === 'input') this.activeInputSections = [];
        else this.activeConfirmSections = [];
        requestAnimationFrame(() => {
            if (!this._connected || this.loading || this.step !== step || this._loadVersion !== version) return;
            if (step === 'input') this.activeInputSections = [...this.allInputSectionNames];
            else this.activeConfirmSections = [...this.allInputSectionNames];
        });
    }

    // ===== 初期化・履歴データ =====

    // モード・商談・Caseの組合せをキーに、不要な重複読込を防止する。
    scheduleLoad() {
        Promise.resolve().then(() => {
            if (!this._connected || !this.opportunityId) return;

            if (!['create', 'view', 'resubmit', 'copy'].includes(this.mode)) {
                this.isInitialized = false;
                this.loading = false;
                this.errorMessage = 'Invalid screen mode.';
                return;
            }
            if (this.mode !== 'create' && !this.caseId) return;

            const key = `${this.mode}:${this.opportunityId}:${this.caseId || ''}`;
            if (key === this._loadKey) return;

            this._loadKey = key;
            this._effectiveMode = this.mode;
            this.step = this.mode === 'view' ? 'confirm' : 'input';
            this.load();
        });
    }

    // 初期表示処理
    // 新規発行はinitData、参照／再発行は履歴取得、コピーは両方を利用する。
    async load() {
        this._existingHistoryDocumentIds = new Set();
        this._newHistoryDocumentIds = new Set();
        this._pendingAccordionExpansion = true;
        this.loading = true;
        this.isInitialized = false;
        this.errorMessage = '';
        const version = ++this._loadVersion;
        this._routeSelectionVersion = (this._routeSelectionVersion || 0) + 1;
        this.historyDetail = {};
        this.selectedRows = [];
        this.productRows = [];
        this.uploadedFiles = [];
        this.uploadedFileIds = [];
        this.custInfo = {};
        this.salesCompanyCode = null;
        ['sampleStatus','requestQty','requestDelvDate','currencyIsoCode','remarks','toUserId','toUserName',
            'cc1UserId','cc1UserName','cc2UserId','cc2UserName','cc3UserId','cc3UserName','cc4UserId','cc4UserName',
            'cc5UserId','cc5UserName','cc6UserId','cc6UserName','cc7UserId','cc7UserName',
        ].forEach((field) => {
            this[field] = null;
        });
        this.notifyBusy();

        try {
            if (this.isCopyMode) {
                // 新規発行と参照の既存APIを利用してコピー初期値を作成する。
                const [result, detail] = await Promise.all([
                    initData({ opportunityId: this.opportunityId }),
                    getIssueHistoryDetail({ opportunityId: this.opportunityId, caseId: this.caseId })
                ]);
                if (version !== this._loadVersion || !this._connected) return;
                const product = (result.products || []).find(row =>
                    row.opportunityLineItemId === detail.opportunityLineItemId);
                if (!detail.opportunityLineItemId || !product) {
                    throw new Error(CopySourceProductInvalid);
                }
                const route = detail.distributionAccountId1
                    ? await getRouteCustomerInfo({ accountId: detail.distributionAccountId1 })
                    : null;
                if (version !== this._loadVersion || !this._connected) return;
                this.applyCopyData(result, detail, product, route);
                this.isInitialized = true;
                return;
            }
            if (!this.isCreateMode) {
                const detail = await getIssueHistoryDetail({
                    opportunityId: this.opportunityId,
                    caseId: this.caseId,
                });
                if (version === this._loadVersion && this._connected) {
                    this.applyHistoryData(detail);
                    this.isInitialized = true;
                }
                return;
            }
            // Apexから初期表示情報取得
            const result = await initData({
                opportunityId: this.opportunityId,
            });

            if (version !== this._loadVersion || !this._connected) return;

            // Apex返却データをdatatableおよび確認画面で扱いやすい行データへ変換する
            this.productRows = result.products.map((item) => {
                return {
                    opportunityLineItemId: item.opportunityLineItemId,
                    productName: item.productName,
                    isSwir: item.isSwir,
                    swirDisplay: item.isSwir ? 'Yes' : 'No',
                    productMasterId: item.productMasterId,
                    productMasterName: item.productMasterName,
                    productMasterCode: item.productMasterCode,
                    requestPrice: null,
                };
            });

            // 顧客審査情報を保持し、EXACTS未設定チェックやCase作成時の参照情報に利用する
            this.custInfo = {
                ...(result.custInfo || {}),
                finalLocation: '', routeLocation: '', salesLocation: ''
            };

            // ポップアップ上部に表示する商談基本情報と通貨選択肢を設定する
            this.salesCompanyCode = result.salesCompanyCode;
            this.currencyIsoCode = result.currencyIsoCode;
            this.currencyOptions = (result.currencyOptions || []).map(
                (value) => ({ label: value, value: value }),
            );
            // Apexから翻訳済みlabelと保存用API valueをそのまま受け取る。
            this.sampleStatusOptions = result.sampleStatusOptions || [];

            // 商談に既に関連付けられているアップロード済みファイルを復元する
            this.uploadedFiles = (result.uploadedFiles || []).map((file) => ({
                documentId: file.documentId,
                name: file.name,
                fileType: file.fileType || '',
                deleting: false,
            }));
            
            this.syncUploadedFileIds();
            this.isInitialized = true;
        } catch (e) {
            console.error('initData error=', JSON.stringify(e));
            if (version !== this._loadVersion || !this._connected) return;
            const message = this.getErrorMessage(e, 'An error occurred while initializing the page.');
            const blockingMessages = [NoOpportunityProducts];
            if (blockingMessages.includes(message)) {
                // 発行を継続できない場合はAlertを表示し、確認後にモーダルを閉じる。
                await LightningAlert.open({ label: SampleRequest, message, theme: 'error' });
                if (version === this._loadVersion && this._connected) {
                    this.dispatchEvent(new CustomEvent('close'));
                }
                return;
            }
            this.errorMessage = message;
        } finally {
            if (version === this._loadVersion) {
                this.loading = false;
                this.notifyBusy();
            }
        }
    }

    /**
     * 発行済みのサンプル依頼Caseの明細を、参照／再発行画面に反映する。
     */
    applyHistoryData(detail) {
        this.historyDetail = detail;
        this.salesCompanyCode = detail.salesCompanyCode;

        // 商談商品IDを商品行の識別子とし、未設定の場合は画面表示用にCase IDを使用する。
        const rowId = detail.opportunityLineItemId || detail.caseId;

        // 発行済みCaseの商品・製品情報を1行にまとめ、初期選択状態にする。
        this.productRows = [
            {
                opportunityLineItemId: rowId,
                productName: detail.productName,
                productMasterId: detail.productMasterId,
                productMasterName: detail.productMasterName,
                productMasterCode: detail.productMasterCode,
                requestPrice: detail.productMasterSigmaPrice,
                isSwir: detail.isSwir === true,
                swirDisplay: detail.isSwir ? 'Yes' : 'No',
            },
        ];
        this.selectedRows = [rowId];

        // 顧客情報の表示に使用するオブジェクトを、取得した明細から作成する。
        this.custInfo = { ...detail };

        // 依頼内容と宛先（To、Cc1～Cc7）を各画面項目の初期値として設定する。
        [
            'sampleStatus', 'requestQty', 'requestDelvDate', 'currencyIsoCode', 'remarks',
            'toUserId', 'toUserName',
            'cc1UserId', 'cc1UserName', 'cc2UserId', 'cc2UserName',
            'cc3UserId', 'cc3UserName', 'cc4UserId', 'cc4UserName',
            'cc5UserId', 'cc5UserName', 'cc6UserId', 'cc6UserName',
            'cc7UserId', 'cc7UserName',
        ].forEach((field) => {
            this[field] = detail[field];
        });

        // 通貨コードを、選択リストの表示ラベルと選択値に使用する。
        this.currencyOptions = (detail.currencyOptions || []).map((value) => ({
            label: value,
            value,
        }));

        // サンプル種別の選択肢には、翻訳済みラベルと保存用のAPI値を使用する。
        this.sampleStatusOptions = detail.sampleStatusOptions || [];

        // 明細取得時点の添付ファイルを既存分として保持し、今回の新規追加分を初期化する。
        this._existingHistoryDocumentIds = new Set(
            (detail.uploadedFiles || []).map((file) => file.documentId)
        );
        this._newHistoryDocumentIds = new Set();

        // 添付ファイル一覧を画面に反映し、一覧に対応するファイルIDを同期する。
        this.uploadedFiles = (detail.uploadedFiles || []).map((file) => ({
            ...file,
        }));
        this.syncUploadedFileIds();

        // 再発行画面を開いた時点でCaseが「差戻し」以外の場合は、
        // 参照モードの確認画面に切り替え、状態が変更されたことを通知する。
        if (this.mode === 'resubmit' && detail.issueStatus !== '差戻し') {
            this._effectiveMode = 'view';
            this.step = 'confirm';
            this.showToast(
                'warning',
                'The Case status has changed, so it is now displayed in view-only mode.',
                'warning',
            );
        }
    }

    /**
     * 既存の履歴明細反映処理を利用し、コピー発行の初期値を設定する。
     * 商談商品は固定し、回答情報・添付資料は引き継がない。
     */
    applyCopyData(result, detail, product, route) {
        const current = result.custInfo || {};
        this.applyHistoryData({
            ...detail,
            salesCompanyCode: result.salesCompanyCode,
            productName: product.productName,
            currencyOptions: result.currencyOptions,
            sampleStatusOptions: result.sampleStatusOptions,
            issueStatus: null,
            returnReason: null,
            uploadedFiles: [],
        });
        // 販売先・最終顧客は新規発行と同じく現在の商談情報を使用する。
        // 同一顧客の場合のみコピー元の住所を引き継ぐ。
        this.custInfo = {
            ...current,
            finalLocation: current.finalAccountId && current.finalAccountId === detail.finalAccountId
                ? detail.finalLocation : '',
            salesLocation: current.salesCompanyAccountId && current.salesCompanyAccountId === detail.salesCompanyAccountId
                ? detail.salesLocation : '',
            // 経由顧客は現行検索条件で再取得し、対象外の場合はクリアする。
            distributionAccountId1: route?.accountId || null,
            routeExactSidId: route?.exactSidId || null,
            routeCustName: route?.accountName || null,
            routeExactSid: route?.exactSidName || null,
            routeDestination: route?.destination || null,
            routeLocation: route ? detail.routeLocation : '',
            routeIsBCustomer: route?.isBCustomer === true,
            routeIsDeadlineExpired: route?.isDeadlineExpired === true,
        };
        // コピー元Caseを登録・更新対象として保持しない。
        this.historyDetail = {};
    }

    // ===== 画面モード・処理状態 =====

    // 新規発行モードかどうかを返す。
    get isCreateMode() {
        return this._effectiveMode === 'create' || this.isCopyMode;
    }

    // コピー発行は新規登録扱いとするが、商談商品は変更不可とする。
    get isCopyMode() {
        return this._effectiveMode === 'copy';
    }

    get canSelectOpportunityProducts() {
        return this.isCreateMode && !this.isCopyMode;
    }

    // 参照モードかどうかを返す。
    get isViewMode() {
        return this._effectiveMode === 'view';
    }

    get isInputStep() {
        return this.step === 'input';
    }

    get isConfirmStep() {
        return this.step === 'confirm';
    }

    // 初期読込・保存・非同期通信の実行中状態をまとめて判定する。
    get busy() {
        return this.loading || this.isProcessing || this.pendingRequests > 0;
    }

    // 初期読込未完了または保存処理中は入力操作を無効化する。
    // 局所的な通信では他の入力項目を無効化しない。
    get mutationDisabled() {
        return !this.isInitialized || this.loading || this.isProcessing;
    }

    // 画面全体の処理中、または添付操作中は添付操作を無効化する。
    get attachmentDisabled() {
        return this.mutationDisabled || this.pendingAttachmentRequests > 0;
    }

    // 処理中またはエラー発生時は実行ボタンを無効化する。
    get executeDisabled() {
        return this.busy || !!this.errorMessage;
    }

    // 保存ボタン活性制御
    get saveDisabled() {
        // ローディング中、エラー表示中、または商品未選択時は保存不可
        return (
            this.busy || this.selectedRows.length === 0 || !!this.errorMessage
        );
    }

    // 参照モード以外の確認画面でのみ実行操作を表示する。
    get showConfirmActions() {
        return this.isConfirmStep && !this.isViewMode;
    }

    // 新規発行時に資料種別の確認表示を有効化する。
    // 新規発行と再発行で実行ボタンのラベルを切り替える。
    get executeLabel() {
        return this.isCreateMode ? Submit : Resubmission;
    }

    // 現在のステップに応じたパネル見出し
    get panelHeader() {
        if (this.isViewMode)
            return `${SampleRequest} ${Reference}（${this.historyDetail.caseNumber || ''}）`;
        if (this.isCopyMode) return `${this.isInputStep ? SampleRequestInput : SampleRequestConfirmation}（${Copy}）`;
        if (this.isCreateMode) return this.isInputStep ? SampleRequestInput : SampleRequestConfirmation;
        return `${Returned} ${Resubmission}（${this.historyDetail.caseNumber || ''}）`;
    }

    // 初期読込・最終保存時のみ全体のローディングを表示する
    get showGlobalSpinner() {
        return this.loading || this.isProcessing;
    }

    // 親コンポーネントへ現在の処理中状態を通知する。
    notifyBusy() {
        this.dispatchEvent(
            new CustomEvent('busychange', { detail: { busy: this.busy } }),
        );
    }

    // 非同期通信数を加算し、必要に応じて添付通信数も管理する。
    startRequest(isAttachment = false) {
        this.pendingRequests += 1;
        if (isAttachment) this.pendingAttachmentRequests += 1;
        this.notifyBusy();
    }

    // 非同期通信の完了を反映し、処理中状態を再通知する。
    endRequest(isAttachment = false) {
        this.pendingRequests -= 1;
        if (isAttachment) this.pendingAttachmentRequests -= 1;
        this.notifyBusy();
    }

    // ===== 商談商品・製品マスタ =====

    // 商品選択変更時
    handleRowSelection(event) {
        if (!this.canSelectOpportunityProducts || this.mutationDisabled) return;
        const eventSelectedRows = event.detail.selectedRows || [];
        this.selectedRows = eventSelectedRows.map(
            (row) => row.opportunityLineItemId,
        );
        this.reopenAllInputSections();
    }

    // 商品選択後に動的表示されたAccordion Sectionをすべて展開する
    reopenAllInputSections() {
        // 一度空にしてAccordionの状態をリセットする
        this.activeInputSections = [];

        // 動的SectionがDOMに反映された後で全Sectionを再展開する
        requestAnimationFrame(() => {
            this.activeInputSections = [...this.allInputSectionNames];
        });
    }

    // 選択した商談商品に紐づく製品マスタの変更・選択解除を処理する。
    async handleProductMasterChange(event) {
        // 参照モードまたは保存処理中は変更を受け付けない。
        if (this.isViewMode || this.isProcessing) return;

        const opportunityLineItemId =
            event.target.dataset.opportunityLineItemId;
        const productMasterId = event.detail.recordId;

        // 対象行に選択後の製品IDを反映し、変更前の製品名・製品コード・SWIR情報をクリアする。
        // 入力済みの希望仕切価格は保持する。
        this.productRows = this.productRows.map((row) =>
            row.opportunityLineItemId === opportunityLineItemId
                ? {
                    ...row,
                    productMasterId,
                    productMasterName: null,
                    productMasterCode: null,
                    requestPrice: row.requestPrice ?? null,
                    isSwir: false,
                    swirDisplay: 'No',
                }
                : row,
        );

        this.startRequest();
        let productMasterInfo = null;

        if (productMasterId) {
            try {
                // 選択した製品の名称・コード・SWIR該当有無を取得する。
                productMasterInfo = await getProductMasterInfo({
                    productMasterId,
                });
            } catch (error) {
                this.showToast(
                    'error',
                    this.getErrorMessage(error, 'Failed to retrieve product information.',),
                    'error',
                );

                // 取得に失敗した製品が現在も選択されている場合のみ、選択を解除する。
                this.productRows = this.productRows.map((row) =>
                    row.opportunityLineItemId === opportunityLineItemId &&
                    row.productMasterId === productMasterId
                        ? { ...row, productMasterId: null }
                        : row,
                );
                return;
            } finally {
                // 取得結果にかかわらず、処理中の通信件数を減算する。
                this.endRequest();
            }
        } else {
            // 選択解除時は製品情報を取得せず、開始時に加算した通信件数を戻す。
            this.endRequest();
        }

        this.productRows = this.productRows.map((row) => {
            // 通信中に別の製品へ変更された場合は、取得結果で現在の選択を上書きしない。
            if (
                row.opportunityLineItemId !== opportunityLineItemId ||
                row.productMasterId !== productMasterId
            ) {
                return row;
            }

            // 対象行に製品情報を反映する。選択解除時は名称・コードを空にし、SWIRを非該当とする。
            return {
                ...row,
                productMasterId: productMasterId,
                productMasterName: productMasterInfo ? productMasterInfo.productMasterName : null,
                productMasterCode: productMasterInfo ? productMasterInfo.productMasterCode : null,
                requestPrice: row.requestPrice ?? null,
                isSwir: productMasterInfo ? productMasterInfo.isSwir : false,
                swirDisplay: productMasterInfo?.isSwir ? 'Yes' : 'No',
            };
        });
    }

    // 希望仕切価格を入力した行のみに反映する。他の行の価格は変更しない。
    handleRequestPriceChange(event) {
        if (this.mutationDisabled) return;
        const opportunityLineItemId = event.target.dataset.opportunityLineItemId;
        const value = event.target.value === '' || event.target.value == null
            ? null : Number(event.target.value);
        this.productRows = this.productRows.map(row =>
            row.opportunityLineItemId === opportunityLineItemId ? { ...row, requestPrice: value } : row
        );
    }

    // 製品マスタ選択が必要な選択中の商品行を返す
    get selectedProductMasterRows() {
        return this.productRows.filter((row) =>
            this.selectedRows.includes(row.opportunityLineItemId),
        );
    }

    get hasSelectedProductMasterRows() {
        return this.selectedProductMasterRows.length > 0;
    }

    // Apexへ渡す商談商品IDと製品マスタIDの対応リストを作成する
    get productMasterSelections() {
        return this.selectedProductMasterRows.map((row) => ({
            opportunityLineItemId: row.opportunityLineItemId,
            productMasterId: row.productMasterId,
            requestPrice: row.requestPrice ?? null,
        }));
    }

    // 選択商品にSWIR製品が含まれるか判定
    get hasSwirProduct() {
        return this.productRows.some(
            (item) =>
                this.selectedRows.includes(item.opportunityLineItemId) &&
                item.isSwir,
        );
    }

    // ===== 顧客・EXACTS =====

    // 参照モード以外は経由顧客が単数の場合も変更できる。
    get isRouteAccountEditable() {
        return this.isInputStep && !this.isViewMode;
    }

    // Account変更時、EXACTSと警告を連動更新し、入力済みの経由顧客住所をクリアする。
    async handleRouteCustomerChange(event) {
        if (!this.isRouteAccountEditable || this.mutationDisabled) return;
        const accountId = event.detail.recordId || null;
        const version = (this._routeSelectionVersion || 0) + 1;
        this._routeSelectionVersion = version;
        const previous = { ...this.custInfo };
        this.custInfo = {
            ...this.custInfo,
            distributionAccountId1: accountId,
            routeExactSidId: null,
            routeCustName: '',
            routeExactSid: '',
            routeDestination: '',
            routeLocation: '',
            routeIsBCustomer: false,
            routeIsDeadlineExpired: false
        };
        if (!accountId) return;
        this.startRequest();
        try {
            const selected = await getRouteCustomerInfo({ accountId });
            if (version !== this._routeSelectionVersion || !this._connected) return;
            this.custInfo = {
                ...this.custInfo,
                distributionAccountId1: selected.accountId,
                routeExactSidId: selected.exactSidId,
                routeCustName: selected.accountName,
                routeExactSid: selected.exactSidName,
                routeDestination: selected.destination,
                routeLocation: '',
                routeIsBCustomer: selected.isBCustomer,
                routeIsDeadlineExpired: selected.isDeadlineExpired
            };
        } catch (error) {
            if (version !== this._routeSelectionVersion || !this._connected) return;
            this.custInfo = { ...previous, routeLocation: '' };
            this.showToast('error', this.getErrorMessage(error, 'Failed to retrieve route customer information.'), 'error');
        } finally {
            this.endRequest();
        }
    }

    // 顧客住所変更時（初期表示値を維持しつつ、利用者の編集値を保存用データへ反映する）
    handleCustomerAddressChange(event) {
        const fieldName = event.target.dataset.field;
        if (!fieldName) {
            return;
        }

        this.custInfo = {
            ...this.custInfo,
            [fieldName]: event.target.value,
        };
    }

    // 販売先顧客名称（Account）詳細画面へのリンク
    get salesAccountUrl() {
        const recordId = this.custInfo?.salesCompanyAccountId;
        return recordId ? `/lightning/r/Account/${recordId}/view` : null;
    }

    // 販売先顧客審査番号（EXACTS）詳細画面へのリンク
    get salesExactsUrl() {
        const recordId = this.custInfo?.salesExactSidId;
        return recordId
            ? `/lightning/r/EXACTS_KOKYAKU__c/${recordId}/view`
            : null;
    }

    // 経由顧客名称（Account）詳細画面へのリンク
    get routeAccountUrl() {
        const recordId = this.custInfo?.distributionAccountId1;
        return recordId ? `/lightning/r/Account/${recordId}/view` : null;
    }

    // 経由顧客審査番号（EXACTS）詳細画面へのリンク
    get routeExactsUrl() {
        const recordId = this.custInfo?.routeExactSidId;
        return recordId
            ? `/lightning/r/EXACTS_KOKYAKU__c/${recordId}/view`
            : null;
    }

    // 最終顧客名称（Account）詳細画面へのリンク
    get finalAccountUrl() {
        const recordId = this.custInfo?.finalAccountId;
        return recordId ? `/lightning/r/Account/${recordId}/view` : null;
    }

    // 最終顧客審査番号（EXACTS）詳細画面へのリンク
    get finalExactsUrl() {
        const recordId = this.custInfo?.finalExactSidId;
        return recordId
            ? `/lightning/r/EXACTS_KOKYAKU__c/${recordId}/view`
            : null;
    }

    // Account数式項目に基づく警告表示（参照・入力・確認の共通判定）
    get showSalesBCustomerWarning() {
        return this.custInfo?.salesIsBCustomer === true;
    }

    get showSalesDeadlineExpiredWarning() {
        return this.custInfo?.salesIsDeadlineExpired === true;
    }

    get showRouteBCustomerWarning() {
        return this.custInfo?.routeIsBCustomer === true;
    }

    get showRouteDeadlineExpiredWarning() {
        return this.custInfo?.routeIsDeadlineExpired === true;
    }

    get showFinalBCustomerWarning() {
        return this.custInfo?.finalIsBCustomer === true;
    }

    get showFinalDeadlineExpiredWarning() {
        return this.custInfo?.finalIsDeadlineExpired === true;
    }

    // 顧客区分別のEXACTS審査情報未設定警告。保存は制限しない。
    // 販売先がSSS(01)の場合は警告を出さず、経由顧客が未選択の場合も警告しない。
    get exactsMissingWarnings() {
        // 初期読込が正常に完了していない場合はEXACTS警告を表示しない。
        if (this.loading || !this.isInitialized) return [];
        const warnings = [];
        if (this.salesCompanyCode !== '01' && !this.custInfo?.salesExactSidId) {
            warnings.push({ key: 'sales', message: SalesExactsMissing });
        }
        if (this.custInfo?.distributionAccountId1 && !this.custInfo?.routeExactSidId) {
            warnings.push({ key: 'route', message: RouteExactsMissing });
        }
        if (this.custInfo?.finalExactSidMissing === true ||
            ((!this.isCreateMode || this.isCopyMode) && !this.custInfo?.finalExactSidId)) {
            warnings.push({ key: 'final', message: FinalExactsMissing });
        }
        return warnings;
    }

    // ===== 依頼内容入力 =====

    // サンプルステータス変更時
    handleSampleStatusChange(event) {
        this.sampleStatus = event.detail.value;
    }

    // サンプル希望数量変更時
    handleRequestQtyChange(event) {
        this.requestQty = event.target.value;
    }

    // 備考変更時
    handleRemarksChange(event) {
        this.remarks = event.target.value;
    }

    // 通貨変更時
    handleCurrencyChange(event) {
        this.currencyIsoCode = event.detail.value;
    }

    // 希望納期変更時
    handleRequestDate(event) {
        this.requestDelvDate = event.target.value;
    }

    // 確認／参照画面ではAPI値ではなく翻訳済みラベルを表示する。
    get sampleStatusDisplay() {
        const option = this.sampleStatusOptions.find((item) => item.value === this.sampleStatus);
        return option ? option.label : this.sampleStatus;
    }

    // ===== 送信先 =====

    handleToUserChange(event) {
        this.updateRecipient('toUserId', event.detail.recordId);
    }

    handleCcUserChange(event) {
        this.updateRecipient(event.target.dataset.field, event.detail.recordId);
    }

    // 宛先ユーザ変更時に表示名を取得し、最新の選択状態に対して反映する。
    async updateRecipient(field, userId) {
        if (this.isViewMode || this.isProcessing) return;
        const nameField = field.replace('Id', 'Name');
        this[field] = userId || null;
        this[nameField] = null;
        if (!userId) return;
        this.startRequest();
        try {
            const name = await getUserName({ userId });
            if (this[field] === userId) this[nameField] = name;
        } catch (error) {
            if (this[field] === userId) {
                this[field] = null;
                this.showToast(
                    'error',
                    this.getErrorMessage(error, 'Failed to retrieve recipient information. Please select a recipient again.',),
                    'error',
                );
            }
        } finally {
            this.endRequest();
        }
    }

    // To宛先が未指定の場合はログインユーザを表示する。
    get toUserDisplay() {
        return this.toUserName || '';
    }

    // Cc1の宛先表示名を返す。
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

    // ===== 添付ファイル =====

    // 新規発行／差戻し再発行の入力画面のみ添付操作を許可する。
    get canEditAttachments() {
        return (this.isCreateMode || this._effectiveMode === 'resubmit') && this.isInputStep;
    }

    // 新規時は商談、履歴参照／再発行時はCaseを添付先とする。
    get attachmentRecordId() {
        return this.isCreateMode ? this.opportunityId : (this.historyDetail.caseId || this.caseId);
    }

    // 再発行時は既存ファイルの資料種別を変更不可とし、今回追加分のみ編集を許可する。
    isFileEditable(documentId) {
        return this.canEditAttachments && (this.isCreateMode || this._newHistoryDocumentIds.has(documentId));
    }

    // 再発行の入力画面では既存ファイルも削除を許可する（参照・確認画面は対象外）。
    isFileDeletable(documentId) {
        return this.canEditAttachments && this.uploadedFiles.some((file) => file.documentId === documentId);
    }

    // ファイル種別の編集可否と削除可否を別々に制御する。
    get inputUploadedFiles() {
        return this.confirmUploadedFiles.map((file) => ({
            ...file,
            editable: this.isFileEditable(file.documentId),
            deletable: this.isFileDeletable(file.documentId),
        }));
    }

    // 画面モードに応じてファイル種別の更新先Apex処理を切り替える。
    async persistFileType(documentId, fileType) {
        if (this.isCreateMode) {
            return updateUploadedFileType({ opportunityId: this.opportunityId, documentId, fileType });
        }
        return updateHistoryFileType({ caseId: this.attachmentRecordId, documentId, fileType });
    }

    // アップロード完了ファイルを取り込み、資料種別を初期設定して一覧を更新する。
    async handleUploadFinished(event) {
        // uploadfinishedは、別の添付リクエスト実行中に届いても取りこぼさない。
        if (!this.canEditAttachments || this.mutationDisabled) return;
        const newFiles = (event.detail.files || [])
            .filter((file) => file.documentId && !this._existingHistoryDocumentIds.has(file.documentId))
            .map((file) => ({ documentId: file.documentId, name: file.name, fileType: null, deleting: false }));
        if (!newFiles.length) return;
        this.startRequest(true);
        try {
            if (!this.isCreateMode) {
                newFiles.forEach((file) => this._newHistoryDocumentIds.add(file.documentId));
            }
            // SWIR製品が含まれる場合はSWIR誓約書、それ以外はその他を初期設定する。
            const defaultFileType = this.hasSwirProduct ? 'SWIR' : 'OTHER';

            const failures = [];
            await Promise.all(newFiles.map(async (file) => {
                try {
                    await this.persistFileType(file.documentId, defaultFileType);
                    file.fileType = defaultFileType;
                } catch (error) {
                    failures.push(error);
                }
            }));
            // 種別保存失敗時も、アップロード済みの実ファイルを画面から消さない。
            const fileMap = new Map(this.uploadedFiles.map((file) => [file.documentId, file]));
            newFiles.forEach((file) => fileMap.set(file.documentId, file));
            this.uploadedFiles = Array.from(fileMap.values());
            this.syncUploadedFileIds();
            if (failures.length) {
                this.showToast('error', this.getErrorMessage(failures[0], 'Failed to save the Description.'), 'error');
            } 
        } finally {
            this.endRequest(true);
        }
    }

    // 資料種別変更を保存し、失敗時は画面上の値を変更前に戻す。
    async handleFileTypeChange(event) {
        if (!this.canEditAttachments || this.attachmentDisabled) return;
        const documentId = event.target.dataset.id;
        if (!this.isFileEditable(documentId) || !this.uploadedFiles.some((file) => file.documentId === documentId)) return;
        this.startRequest(true);
        try {
            const fileType = event.detail.value;
            const previousFile = this.uploadedFiles.find(
                (file) => file.documentId === documentId,
            );
            const previousType = previousFile?.fileType || '';

            this.uploadedFiles = this.uploadedFiles.map((file) =>
                file.documentId === documentId ? { ...file, fileType } : file,
            );

            try {
                await this.persistFileType(documentId, fileType);
            } catch (e) {
                this.uploadedFiles = this.uploadedFiles.map((file) =>
                    file.documentId === documentId
                        ? { ...file, fileType: previousType }
                        : file,
                );
                this.showToast('error', this.getErrorMessage(e, 'Failed to save the Description.'), 'error',);
            }
        } finally {
            this.endRequest(true);
        }
    }

    // 既存・新規を問わず削除可能な添付ファイルを、成功時のみ一覧から除外する。
    async handleDeleteFile(event) {
        if (!this.canEditAttachments || this.attachmentDisabled) return;
        const documentId = event.currentTarget.dataset.id;
        if (!this.isFileDeletable(documentId)) return;

        // 削除確認ダイアログを表示する。
        const confirmed = await LightningConfirm.open({
            message: this.label.DeleteConfirmMessage,
            label: this.label.DeleteConfirmTitle,
            theme: 'warning'
        });

        // キャンセルした場合は削除処理を実行しない。
        if (!confirmed) return;

        // 確認中に画面状態が変化した場合は削除しない。
        if (!this.canEditAttachments || this.attachmentDisabled ||
            !this.isFileDeletable(documentId) ||
            !this.uploadedFiles.some(file => file.documentId === documentId)) return;

        this.startRequest(true);
        try {
            const targetFile = this.uploadedFiles.find(
                (file) => file.documentId === documentId,
            );
            if (!targetFile) {
                return;
            }

            this.uploadedFiles = this.uploadedFiles.map((file) =>
                file.documentId === documentId
                    ? { ...file, deleting: true }
                    : file,
            );

            try {
                if (this.isCreateMode) {
                    await deleteUploadedFile({ opportunityId: this.opportunityId, documentId });
                } else {
                    await deleteHistoryFile({ caseId: this.attachmentRecordId, documentId });
                    this._newHistoryDocumentIds.delete(documentId);
                }
                this.uploadedFiles = this.uploadedFiles.filter(
                    (file) => file.documentId !== documentId,
                );
                this.syncUploadedFileIds();
            } catch (e) {
                this.uploadedFiles = this.uploadedFiles.map((file) =>
                    file.documentId === documentId
                        ? { ...file, deleting: false }
                        : file,
                );
                this.showToast(
                    'error',
                    this.getErrorMessage(e, 'Failed to delete the file.'),
                    'error',
                );
            }
        } finally {
            this.endRequest(true);
        }
    }

    // 保存リクエストに渡すContentDocument ID一覧を画面の添付情報から再作成する。
    syncUploadedFileIds() {
        this.uploadedFileIds = this.uploadedFiles.map(
            (file) => file.documentId,
        );
    }

    // 添付ファイル有無判定
    get hasUploadedFiles() {
        return (
            Array.isArray(this.uploadedFiles) && this.uploadedFiles.length > 0
        );
    }

    // 確認画面用：資料種別API値を表示ラベルへ変換する
    get confirmUploadedFiles() {
        return (this.uploadedFiles || []).map((file) => {
            const option = this.fileTypeOptions.find(
                (item) => item.value === file.fileType,
            );
            return {
                ...file,
                fileTypeLabel: option
                    ? option.label
                    : this.isCreateMode || this._newHistoryDocumentIds.has(file.documentId)
                      ? 'Not Selected'
                      : Other,
                downloadUrl: `/sfc/servlet.shepherd/document/download/${file.documentId}`,
            };
        });
    }

    // アップロード済み資料にSWIR誓約書が含まれるか判定する。
    get hasSwirLetter() {
        return this.uploadedFiles.some((file) => file.fileType === 'SWIR');
    }

    // ===== 履歴・差戻し表示 =====

    // 差戻し状態かつ理由が存在する場合に、差戻し理由を表示する。
    get showReturnReason() {
        return this.historyDetail.issueStatus === '差戻し' && !!this.historyDetail.returnReason;
    }

    // 履歴情報に保持された差戻し理由を返す。
    get returnReason() {
        return this.historyDetail.returnReason;
    }

    // ===== 入力チェック・保存・画面終了 =====

    // 入力完了時の確認画面遷移前チェック
    handleInputComplete() {
        if (this.isViewMode || this.busy) return;
        this.errorMessage = '';
        const inputs = this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-record-picker, lightning-textarea'
        );
        let firstInvalidField = null;
        // 全項目をチェックし、最初のエラー項目を保持する。
        for (const input of inputs) {
            if (input.reportValidity && !input.reportValidity() && !firstInvalidField) {
                firstInvalidField = input;
            }
        }
        if (firstInvalidField) {
            // エラー表示の反映後にスクロール・フォーカスを行う。
            requestAnimationFrame(() => {
                if (!this._connected || !this.isInputStep || !firstInvalidField.isConnected) return;
                firstInvalidField.scrollIntoView({ block: 'center', behavior: 'auto' });
                if (typeof firstInvalidField.focus === 'function') firstInvalidField.focus();
            });
            return;
        }

        if (this.hasSwirProduct && !this.hasSwirLetter) {
            this.showToast('error', SwirLetterRequired, 'error',);
            return;
        }

        this._pendingAccordionExpansion = true;
        this.step = 'confirm';
    }

    // 確認画面から入力画面へ戻る
    handleBackToInput() {
        if (!this.busy && !this.isViewMode) {
            this._pendingAccordionExpansion = true;
            this.step = 'input';
        }
    }

    // 確認画面で実行ボタン押下時に保存処理を開始する
    handleExecute() {
        this.save();
    }

    // 入力値を新規発行／再発行で共通のリクエスト形式にまとめる。
    buildRequest() {
        const common = {
            opportunityId: this.opportunityId,
            sampleStatus: this.sampleStatus,
            requestQty: this.requestQty === '' ? null : this.requestQty,
            remarks: this.remarks,
            requestDelvDate: this.requestDelvDate || null,
            currencyIsoCode: this.currencyIsoCode,
            finalCustomerAddress: this.custInfo.finalLocation,
            routeCustomerAddress: this.custInfo.routeLocation,
            selectedRouteAccountId: this.custInfo.distributionAccountId1 || null,
            salesCustomerAddress: this.custInfo.salesLocation,
            uploadedFileIds: [...this.uploadedFileIds],
            toUserId: this.toUserId,
            cc1UserId: this.cc1UserId,
            cc2UserId: this.cc2UserId,
            cc3UserId: this.cc3UserId,
            cc4UserId: this.cc4UserId,
            cc5UserId: this.cc5UserId,
            cc6UserId: this.cc6UserId,
            cc7UserId: this.cc7UserId,
        };
        return this.isCreateMode
            ? {
                  ...common,
                  opportunityLineItemIds: [...this.selectedRows],
                  productMasterSelections: this.productMasterSelections,
              }
            : {
                  ...common,
                  targetCaseId: this.historyDetail.caseId,
                  productMasterId:
                      this.selectedProductMasterRows[0]?.productMasterId,
                  requestPrice: this.selectedProductMasterRows[0]?.requestPrice ?? null,
              };
    }

    // 確認画面の入力内容をApexに送信し、新規登録または差戻し再発行を実行する。
    async save() {
        if (this.isViewMode || !this.isConfirmStep || this.busy) return;
        this.isProcessing = true;
        this.errorMessage = '';
        this.notifyBusy();
        try {
            const requestJson = JSON.stringify(this.buildRequest());
            const result = this.isCreateMode
                ? await save({ requestJson })
                : await resubmitReturnedCase({ requestJson });
            this.showToast(Success, result.message, 'success');
            this.dispatchEvent(
                new CustomEvent('success', {
                    detail: {
                        mode: this._effectiveMode,
                        caseId: this.historyDetail.caseId,
                    },
                }),
            );
        } catch (error) {
            this.errorMessage = this.getErrorMessage(error, 'An error occurred during execution.',);
            this.showToast('error', this.errorMessage, 'error');
            if (!this.isCreateMode)
                this.dispatchEvent(new CustomEvent('refreshrequest'));
        } finally {
            this.isProcessing = false;
            this.notifyBusy();
        }
    }

    // 処理中以外の場合に親コンポーネントへ閉じるイベントを通知する。
    close() {
        if (!this.busy) this.dispatchEvent(new CustomEvent('close'));
    }

    // ===== 共通処理 =====

    // トースト表示共通処理
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            }),
        );
    }

    // Apexエラーメッセージ取得共通処理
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