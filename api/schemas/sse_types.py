"""
SSE 帧 type 常量与数据模型。
所有流式帧通过 `event: message` + `data: {...}` 下发。
"""


class SSEType:
    TEXT = "text"
    FIELD_UPDATE = "field_update"
    COMPLETENESS = "completeness"
    CONTRACT_PREVIEW = "contract_preview"
    RISK_SUMMARY = "risk_summary"
    RISK_CARD = "risk_card"
    DONE = "done"
    ERROR = "error"


# 所有 field id 的顺序 — 与客户端 ContractField.all 一致
FIELD_IDS = [
    "lessor",
    "lessee",
    "address",
    "term",
    "rent",
    "deposit",
    "paymentCycle",
    "maintenance",
    "earlyTermination",
    "breach",
    "others",
]

FIELD_TITLES = {
    "lessor": "出租方",
    "lessee": "承租方",
    "address": "地址",
    "term": "租期",
    "rent": "租金",
    "deposit": "押金",
    "paymentCycle": "付款周期",
    "maintenance": "维修责任",
    "earlyTermination": "提前解约",
    "breach": "违约责任",
    "others": "其他约定",
}
