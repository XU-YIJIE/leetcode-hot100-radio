class Solution:
    def maxProfit(self, prices):
        low = float("inf")
        best = 0
        for price in prices:
            # 先假设今天卖出，再更新最低买入价
            best = max(best, price - low)
            low = min(low, price)
        return best
