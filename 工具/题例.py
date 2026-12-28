"""把两端共用的测试数据排成中文题例。只写构建目录，保留原始口播讲稿。"""
import json
from pathlib import Path
import sys

SOURCE = Path(__file__).resolve().parents[1] / "资源" / "题例.json"
OPERATIONS = {
    "put": "写入", "get": "读取", "push": "压入", "pop": "弹出", "getMin": "求最小值",
    "insert": "插入", "search": "查单词", "startsWith": "查前缀",
    "addNum": "加入", "findMedian": "求中位数",
}


def read_samples():
    return {int(k): v for k, v in json.loads(SOURCE.read_text("utf-8")).items()}


def literal(value):
    if isinstance(value, bool):
        return "真" if value else "假"
    if value is None:
        return "空"
    if isinstance(value, list):
        return "[" + ", ".join(map(literal, value)) + "]"
    return json.dumps(value, ensure_ascii=False, allow_nan=False)


def parameter(name, value):
    if name == "操作":
        def step(method, *args):
            args = ", ".join(map(literal, args))
            return OPERATIONS[method] + ("(" + args + ")" if args else "")
        return " → ".join(step(*op) for op in value)
    if name == "棋盘":
        return "\n".join(value)
    if name in ("树", "树一", "树二"):
        name += "（层序）"
    return f"{name} = {literal(value)}"


def render(number, sample):
    inputs, output = sample["input"], sample["output"]
    given = "，".join(parameter(k, v) for k, v in inputs.items())
    result = literal(output)
    if "操作" in inputs:
        result = "查询结果 " + result
    elif number in (142, 160, 236):
        result = f"值为 {output} 的节点"
    elif number == 37:
        result = "\n".join(output)
    elif number == 51:
        result = "\n\n".join("\n".join(board) for board in output)
    fields = dict(input=given, output=result, explanation=sample["explanation"])
    if not inputs or not all(field.strip() for field in fields.values()):
        raise ValueError(f"第 {number} 题的题例不完整")
    return fields


def write_catalog(questions, samples, destination):
    rows = []
    for q in questions:
        number = q["id"]
        if number not in samples:
            raise ValueError(f"第 {number} 题缺少题例")
        rows.append({**q, "sample": render(number, samples[number])})
    destination.write_text(json.dumps(rows, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    source, target = map(Path, sys.argv[1:])
    write_catalog(json.loads(source.read_text("utf-8")), read_samples(), target)
