class MinStack:
    def __init__(self):
        self.stack = []

    def push(self, val):
        # 每一层同时记住截至这一层的最小值
        low = val
        if self.stack:
            low = min(low, self.getMin())
        self.stack.append((val, low))

    def pop(self):
        self.stack.pop()

    def top(self):
        return self.stack[-1][0]

    def getMin(self):
        return self.stack[-1][1]
