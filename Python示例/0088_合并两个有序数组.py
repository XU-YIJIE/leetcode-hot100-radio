class Solution:
    def merge(self, nums1, m, nums2, n):
        i, j = m - 1, n - 1
        k = m + n - 1
        # 从尾部写入，避免覆盖尚未读取的数
        while j >= 0:
            if i >= 0 and nums1[i] > nums2[j]:
                nums1[k] = nums1[i]
                i -= 1
            else:
                nums1[k] = nums2[j]
                j -= 1
            k -= 1
