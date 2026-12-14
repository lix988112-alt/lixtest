/**
 * @ファイル名　　　　: sfa_accountActivitTimelineComp.js
 * @説明　　　　　　　: SFA
 *
 * @作成者　　　　　　: 呉貴成
 * ==========================================================================
 * バージョン　　　　　日付　　　　　　作成者　　　　　　修正点
 * ==========================================================================
 * 1.0　　　　　　　　2024/06/01　　呉貴成　　　　　　初期バージョン
 */
import { LightningElement, api, wire, track } from "lwc";
import TIME_ZONE from "@salesforce/i18n/timeZone";
import getActivitTimelineInfo from "@salesforce/apex/CRM_AccountActivitTimelineCtrl.getActivitTimelineInfo";
import setActivitTimelineInfo from "@salesforce/apex/CRM_AccountActivitTimelineCtrl.setActivitTimelineInfo";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from "@salesforce/apex";

export default class sfa_accountActivitTimelineComp extends LightningElement {
    @track isEditCommentsOpen = false;
    @track isChangeDateOpen = false;
    @track isChangeStatusOpen = false;
    @track isChangePriorityOpen = false;
    @track taskId = "";
    @track taskComments = "";
    @track taskDueDate;
    @track taskStatus = "";
    @track taskPriority = "";
    @track expandLab = "Expand All";
    wiredDataResult;
    isLoading = false;

    get taskStatusOpt() {
        return [
            { label: "--None--", value: "" },
            { label: "Open", value: "Open" },
            { label: "In Progress", value: "In Progress" },
            { label: "Delayed", value: "Delayed" },
            { label: "Pending", value: "Pending" },
            { label: "Cancelled", value: "Cancelled" },
            { label: "Completed", value: "Completed" }
        ];
    }

    get taskPriorityOpt() {
        return [
            { label: "--None--", value: "" },
            { label: "High", value: "High" },
            { label: "Normal", value: "Normal" }
        ];
    }

    handleClose() {
        this.isEditCommentsOpen = false;
        this.isChangeDateOpen = false;
        this.isChangeStatusOpen = false;
        this.isChangePriorityOpen = false;
    }

    handleTaskCommentsChange(event) {
        this.taskComments = event.target.value;
    }

    handleTaskCommentsSave() {
        let data = {
            Id: this.taskId,
            Description: this.taskComments
        };
        // 検索条件を更新します
        setActivitTimelineInfo({
            dataJson: JSON.stringify(data)
        }).then((result) => {
            if (result) {
                // JSONデータをオブジェクトに変換
                let _error = result["error"];
                if (_error) {
                    // console.log("_error:=" + "insufficient access rights on object id");
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Review the following errors",
                            message: "insufficient access rights on object id",
                            variant: "error"
                        })
                    );
                } else {
                    this.isEditCommentsOpen = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Success",
                            message: "Task saved successfully",
                            variant: "success"
                        })
                    );
                }
            }
        });
    }

    handleTaskDueDateChange(event) {
        this.taskDueDate = event.target.value;
    }

    handleTaskDueDateSave() {
        let data = {
            Id: this.taskId,
            ActivityDate: this.taskDueDate
        };
        // 検索条件を更新します
        setActivitTimelineInfo({
            dataJson: JSON.stringify(data)
        }).then((result) => {
            if (result) {
                // JSONデータをオブジェクトに変換
                let _error = result["error"];
                if (_error) {
                    // console.log("_error:=" + "insufficient access rights on object id");
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Review the following errors",
                            message: "insufficient access rights on object id",
                            variant: "error"
                        })
                    );
                } else {
                    this.isChangeDateOpen = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Success",
                            message: "Task saved successfully",
                            variant: "success"
                        })
                    );
                }
            }
        });
    }

    handleTaskStatusChange(event) {
        this.taskStatus = event.target.value;
    }

    handleTaskStatusSave() {
        if (!this.taskStatus) {
            return;
        }
        let data = {
            Id: this.taskId,
            Status: this.taskStatus
        };
        // 検索条件を更新します
        setActivitTimelineInfo({
            dataJson: JSON.stringify(data)
        }).then((result) => {
            if (result) {
                // JSONデータをオブジェクトに変換
                let _error = result["error"];
                if (_error) {
                    // console.log("_error:=" + "insufficient access rights on object id");
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Review the following errors",
                            message: "insufficient access rights on object id",
                            variant: "error"
                        })
                    );
                } else {
                    this.isChangeStatusOpen = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Success",
                            message: "Task saved successfully",
                            variant: "success"
                        })
                    );
                }
            }
        });
    }

    handleTaskPriorityChange(event) {
        this.taskPriority = event.target.value;
    }

    handleTaskPrioritySave() {
        if (!this.taskPriority) {
            return;
        }
        let data = {
            Id: this.taskId,
            Priority: this.taskPriority
        };
        // 検索条件を更新します
        setActivitTimelineInfo({
            dataJson: JSON.stringify(data)
        }).then((result) => {
            if (result) {
                // JSONデータをオブジェクトに変換
                let _error = result["error"];
                if (_error) {
                    // console.log("_error:=" + "insufficient access rights on object id");
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Review the following errors",
                            message: "insufficient access rights on object id",
                            variant: "error"
                        })
                    );
                } else {
                    this.isChangePriorityOpen = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: "Success",
                            message: "Task saved successfully",
                            variant: "success"
                        })
                    );
                }
            }
        });
    }

    actionclick(event) {
        if (event && event.detail) {
            // console.log("event.detail.id:=" + event.detail.id);
            let taskData = this.allDataMap["tasks"];
            this.taskId = event.detail.id && event.detail.id.split("-")[0];
            if (event.detail.name.indexOf("edit_comments") > -1) {
                if (taskData) {
                    let taskInfo = taskData.filter((o) => o.Id === this.taskId);
                    if (taskInfo && taskInfo.length > 0) {
                        this.taskComments = this.taskComments || taskInfo[0].Description || "";
                    }
                }
                this.isEditCommentsOpen = true;
            } else if (event.detail.name.indexOf("edit_date") > -1) {
                if (taskData) {
                    let taskInfo = taskData.filter((o) => o.Id === this.taskId);
                    if (taskInfo && taskInfo.length > 0) {
                        this.taskDueDate = this.taskDueDate || taskInfo[0].ActivityDate || "";
                    }
                }
                this.isChangeDateOpen = true;
            } else if (event.detail.name.indexOf("edit_status") > -1) {
                if (taskData) {
                    let taskInfo = taskData.filter((o) => o.Id === this.taskId);
                    if (taskInfo && taskInfo.length > 0) {
                        this.taskStatus = this.taskStatus || taskInfo[0].Status || "";
                    }
                }
                this.isChangeStatusOpen = true;
            } else if (event.detail.name.indexOf("edit_priority") > -1) {
                if (taskData) {
                    let taskInfo = taskData.filter((o) => o.Id === this.taskId);
                    if (taskInfo && taskInfo.length > 0) {
                        this.taskPriority = this.taskPriority || taskInfo[0].Priority || "";
                    }
                }
                this.isChangePriorityOpen = true;
            } else if (event.detail.name.indexOf("edit") > -1) {
                let url = "";
                if (event.detail.targetName.indexOf("event") > -1) {
                    url =
                        "/lightning/r/Event/" +
                        this.taskId +
                        "/edit?navigationLocation=DETAIL&count=1&backgroundContext=%2Flightning%2Fr%2FEvent%2F" +
                        this.taskId +
                        "%2Fview";
                } else if (event.detail.targetName.indexOf("task") > -1) {
                    url =
                        "/lightning/r/Task/" +
                        this.taskId +
                        "/edit?navigationLocation=DETAIL&count=1&backgroundContext=%2Flightning%2Fr%2FTask%2F" +
                        this.taskId +
                        "%2Fview";
                }
                window.location.href = url;
            }
        }
    }

    // レコードID
    @api recordId;
    @track itemInfo = {};
    @track dataWhrJson = "";
    allDataMap = {};

    // 初期化
    @wire(getActivitTimelineInfo, { recordId: "$recordId", dataWhrJson: "$dataWhrJson" })
    wireActivitTimelineInfo(result) {
        this.wiredDataResult = result;
        if (result && result.data) {
            // 最新データセットの処理
            // console.log("result.data:=" + JSON.stringify(result.data));
            // JSONデータをオブジェクトに変換
            let dataMap = result.data;
            for (let key of Object.keys(dataMap)) {
                // テーブルに新しいデータを追加します
                this.allDataMap[key] = [...dataMap[key]];
            }
            let _items = [];
            // オプションに割り当てる
            const timeOptions = {
                year: "numeric",
                month: "short",
                day: "numeric",
                hour: "numeric",
                minute: "numeric",
                second: "numeric",
                hour12: false,
                timeZone: TIME_ZONE,
                timeZoneName: "shortOffset"
            };
            let userid = dataMap["userid"];
            for (const [idx, obj] of Object.entries(dataMap["event"] || {})) {
                // 同じ関数を使って日付を標準化する
                const timeObj = {};
                if (obj.StartDateTime) {
                    new Intl.DateTimeFormat("jp", timeOptions).formatToParts(new Date(obj.StartDateTime)).forEach((element) => {
                        timeObj[`${element.type}`] = element.value;
                    });
                }
                let rowData = {
                    id: obj.Id,
                    name: "event-" + idx,
                    title: obj.Subject || "[No subject]",
                    description:
                        obj.OwnerId.indexOf(userid) > -1
                            ? 'You had an event about <a target="_blank" data-recordid="' +
                              obj.WhatId +
                              '" rel="noreferrer" href="/lightning/r/' +
                              obj.WhatId +
                              '/view" style="border-bottom: var(--slds-g-sizing-border-1, var(--lwc-borderWidthThin, 1px)) dotted; margin: .125rem .125rem; text-decoration: none;">' +
                              obj["What"]["Name"] +
                              "</a>"
                            : '<a target="_blank" data-recordid="' +
                              obj.OwnerId +
                              '" rel="noreferrer" href="/lightning/r/' +
                              obj.OwnerId +
                              '/view" style="border-bottom: var(--slds-g-sizing-border-1, var(--lwc-borderWidthThin, 1px)) dotted; margin: .125rem .125rem; text-decoration: none;">' +
                              obj["Owner"]["Name"] +
                              "</a>" +
                              ' had an event about <a target="_blank" data-recordid="' +
                              obj.WhatId +
                              '" rel="noreferrer" href="/lightning/r/' +
                              obj.WhatId +
                              '/view" style="border-bottom: var(--slds-g-sizing-border-1, var(--lwc-borderWidthThin, 1px)) dotted; margin: .125rem .125rem; text-decoration: none;">' +
                              obj["What"]["Name"] +
                              "</a>",
                    icons: [],
                    datetimeValue: obj.StartDateTime
                        ? `${timeObj.year}/${timeObj.month}/${timeObj.day} ${timeObj.hour}:${timeObj.minute}`
                        : "No due date",
                    datetimeFormat: "t | LL/dd",
                    href: "/lightning/r/" + obj.Id + "/view",
                    iconName: "standard:event",
                    fields: [
                        {
                            // 説明
                            label: "Description",
                            value: obj.Description,
                            type: "text"
                        }
                    ],
                    closed: true
                };
                _items.push(rowData);
            }
            for (const [idx, obj] of Object.entries(dataMap["tasks"] || {})) {
                if (obj.TaskSubtype != "Task" && obj.TaskSubtype != "Call") {
                    continue;
                }
                let rowData = {
                    id: obj.Id,
                    name: "task-" + idx,
                    title: obj.Subject || "[No subject]",
                    isClosed: obj.IsClosed,
                    description:
                        obj.OwnerId.indexOf(userid) > -1
                            ? (obj.TaskSubtype == "Task"
                                  ? "You had a task about "
                                  : obj.TaskSubtype == "Call"
                                  ? "You logged a call about "
                                  : "") +
                              '<a target="_blank" data-recordid="' +
                              obj.WhatId +
                              '" rel="noreferrer" href="/lightning/r/' +
                              obj.WhatId +
                              '/view" style="border-bottom: var(--slds-g-sizing-border-1, var(--lwc-borderWidthThin, 1px)) dotted; margin: .125rem .125rem; text-decoration: none;">' +
                              obj["What"]["Name"] +
                              "</a>"
                            : '<a target="_blank" data-recordid="' +
                              obj.OwnerId +
                              '" rel="noreferrer" href="/lightning/r/' +
                              obj.OwnerId +
                              '/view" style="border-bottom: var(--slds-g-sizing-border-1, var(--lwc-borderWidthThin, 1px)) dotted; margin: .125rem .125rem; text-decoration: none;">' +
                              obj["Owner"]["Name"] +
                              "</a>" +
                              (obj.TaskSubtype == "Task"
                                  ? " had a task about "
                                  : obj.TaskSubtype == "Call"
                                  ? " logged a call about "
                                  : "") +
                              '<a target="_blank" data-recordid="' +
                              obj.WhatId +
                              '" rel="noreferrer" href="/lightning/r/' +
                              obj.WhatId +
                              '/view" style="border-bottom: var(--slds-g-sizing-border-1, var(--lwc-borderWidthThin, 1px)) dotted; margin: .125rem .125rem; text-decoration: none;">' +
                              obj["What"]["Name"] +
                              "</a>",
                    icons: [],
                    datetimeValue: obj.ActivityDate || "No due date",
                    datetimeFormat: "LL/dd",
                    href: "/lightning/r/" + obj.Id + "/view",
                    iconName: "standard:" + (obj.TaskSubtype == "Task" ? "task" : obj.TaskSubtype == "Call" ? "log_a_call" : ""),
                    fields: [
                        {
                            // 説明
                            label: "Description",
                            value: obj.Description,
                            type: "text"
                        }
                    ],
                    closed: true
                };
                _items.push(rowData);
            }
            this.itemInfo = {
                items: [..._items],
                whrInfo: this.dataWhrJson ? JSON.parse(this.dataWhrJson) : {}
            };
        } else if (result.error) {
            console.log("NG:=" + result.error);
        }
        // console.log("result:=" + result);
    }

    actions = [
        {
            label: "Edit",
            name: "edit",
            iconName: "utility:edit"
        },
        {
            label: "Edit Comments",
            name: "edit_comments",
            iconName: "utility:edit"
        },
        {
            label: "Change Date",
            name: "edit_date",
            iconName: "utility:edit"
        },
        {
            label: "Change Status",
            name: "edit_status",
            iconName: "utility:edit"
        },
        {
            label: "Change Priority",
            name: "edit_priority",
            iconName: "utility:edit"
        }
    ];

    timelineSettingChgHandler(event) {
        console.log(JSON.stringify(event.detail));
        this.dataWhrJson = JSON.stringify(event.detail);
    }

    refreshData() {
        // ローディングを開始します
        this.startLoading();
        refreshApex(this.wiredDataResult).finally(() => {
            // ローディングを停止します
            this.stopLoading();
        });
    }

    // Collapse All , Expand All
    expandAll() {
        let closed = !(this.expandLab == "Expand All");
        this.expandLab = closed ? "Expand All" : "Collapse All";
        if (this.itemInfo.items) {
            let _items = [];
            this.itemInfo.items.forEach((item) => {
                item.closed = closed;
                _items.push(item);
            });
            // this.itemInfo.items = [..._items];
            this.itemInfo = JSON.parse(
                JSON.stringify({
                    items: [..._items],
                    whrInfo: this.dataWhrJson ? JSON.parse(this.dataWhrJson) : {}
                })
            );
        }
    }

    // ローディングを開始します
    startLoading() {
        this.isLoading = true;
    }

    // ローディングを停止します
    stopLoading() {
        this.isLoading = false;
    }
}