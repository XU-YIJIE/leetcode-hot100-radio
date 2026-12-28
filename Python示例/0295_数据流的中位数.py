from heapq import heappush, heappop


class MedianFinder:
    def __init__(self):
        self.left = []
        self.right = []

    def addNum(self, num):
        a, b = self.left, self.right
        # 较小的一半存负数，用小顶堆模拟大顶堆
        heappush(a, -num)
        heappush(b, -heappop(a))
        if len(b) > len(a):
            heappush(a, -heappop(b))

    def findMedian(self):
        a, b = self.left, self.right
        if len(a) > len(b):
            return -a[0]
        return (b[0] - a[0]) / 2
