"""用标准库执行全部 Python 示例，给链表和树题提供与题目相同的节点接口。"""
from copy import deepcopy
from itertools import permutations
from pathlib import Path
import runpy
import unittest
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"工具"))
from 题例 import read_samples, render


class ListNode:
    def __init__(self, val=0, next=None):
        self.val, self.next = val, next


class Node:
    def __init__(self, x, next=None, random=None):
        self.val, self.next, self.random = x, next, random


class TreeNode:
    def __init__(self, val=0, left=None, right=None):
        self.val, self.left, self.right = val, left, right


def chain(*values):
    head = None
    for x in reversed(values):
        head = ListNode(x, head)
    return head


def values(head):
    result, seen = [], set()
    while head:
        if head in seen:
            raise AssertionError("链表出现意外的环")
        result.append(head.val)
        seen.add(head)
        head = head.next
    return result


base = Path(__file__).resolve().parents[1] / "Python示例"
files = {int(p.name.split("_")[0]): p for p in base.glob("*.py")}
loaded = {}


def example(number, name="Solution"):
    if number not in loaded:
        loaded[number] = runpy.run_path(str(files[number]), init_globals={
            "ListNode": ListNode, "TreeNode": TreeNode, "Node": Node,
        })
    return loaded[number][name]


def solve(number):
    return example(number)()


def tree(level):
    """用题例里的层序数组建树。空位没有孩子。"""
    nodes = [TreeNode(v) if v is not None else None for v in level]
    rest = iter(nodes[1:])
    for node in nodes:
        if node is not None:
            node.left, node.right = next(rest, None), next(rest, None)
    return nodes[0]


def level_order(root):
    queue, result = [root], []
    for node in queue:
        if node is None:
            result.append(None)
        else:
            result.append(node.val)
            queue.extend([node.left, node.right])
    while result and result[-1] is None:
        result.pop()
    return result


def run_sample(number, params):
    # 多次查询的题例只展示读取操作返回的值。
    structures = {146: "LRUCache", 155: "MinStack", 208: "Trie", 295: "MedianFinder"}
    if number in structures:
        operations = params.pop("操作")
        obj = example(number, structures[number])(*params.values())
        results = []
        for method, *args in operations:
            item = getattr(obj, method)(*args)
            if item is not None:
                results.append(item)
        return results

    obj = solve(number)
    method, = [name for name in vars(type(obj)) if not name.startswith("_")]
    call = getattr(obj, method)
    if number in (141, 142):
        nodes = [ListNode(x) for x in params["链表"]]
        for left, right in zip(nodes, nodes[1:]):
            left.next = right
        nodes[-1].next = nodes[params["尾接下标"]]
        answer = call(nodes[0])
        return answer.val if number == 142 else answer
    if number == 160:
        shared = chain(*params["公共尾部"])

        def joined(prefix):
            head = shared
            for value in reversed(prefix):
                head = ListNode(value, head)
            return head
        answer = call(joined(params["前段一"]), joined(params["前段二"]))
        if answer is not shared:
            raise AssertionError("相交链表返回的不是同一节点")
        return answer.val
    if number == 138:
        pairs = params["节点"]
        nodes = [Node(value) for value, _ in pairs]
        for i, (_, target) in enumerate(pairs):
            nodes[i].next = nodes[i + 1] if i + 1 < len(nodes) else None
            nodes[i].random = nodes[target] if target is not None else None
        copies = []
        head = call(nodes[0])
        while head is not None:
            if head in nodes or head in copies:
                raise AssertionError("链表副本含旧节点或环")
            copies.append(head)
            head = head.next
        return [[p.val, copies.index(p.random) if p.random else None] for p in copies]

    args = []
    for label, value in params.items():
        if label in ("链表", "链表一", "链表二"):
            value = chain(*value)
        elif label == "链表组":
            value = [chain(*part) for part in value]
        elif label in ("树", "树一", "树二"):
            value = tree(value)
        elif number in (36, 37, 79, 85, 200) and isinstance(value, list):
            value = [list(row) for row in value]
        args.append(value)
    if number == 236:
        nodes = [args[0]]
        for node in nodes:
            nodes.extend(x for x in (node.left, node.right) if x)
        by_value = {node.val: node for node in nodes}
        return call(args[0], by_value[args[1]], by_value[args[2]]).val
    answer = call(*args)
    if number in (31, 48, 73, 75, 88, 189, 283):
        return args[0]
    if number == 37:
        return ["".join(row) for row in args[0]]
    if number in (99, 114):
        return level_order(args[0])
    if number in (105, 108, 226):
        return level_order(answer)
    if number == 95:
        return [level_order(node) for node in answer]
    if isinstance(answer, ListNode):
        return values(answer)
    return answer


class DisplaySamples(unittest.TestCase):
    def test_samples(self):
        samples = read_samples()
        self.assertEqual(set(samples), set(files))
        for number, sample in samples.items():
            with self.subTest(number=number):
                render(number, sample)
                expected = sample["output"]
                actual = run_sample(number, deepcopy(sample["input"]))
                if number in (15, 17, 18, 22, 30, 39, 40, 46, 47, 49, 51, 77, 78, 90, 93, 95, 131, 347):
                    self.assertCountEqual(actual, expected)
                else:
                    self.assertEqual(actual, expected)
        print(f"已逐题执行并核对 {len(samples)} 道题的输入和输出。")


class Examples(unittest.TestCase):
    @classmethod
    def tearDownClass(cls):
        missing = files.keys() - loaded.keys()
        if missing or len(files) != 155 or len(list(base.glob("*.py"))) != 155:
            raise AssertionError(f"需要 155 份独立示例，已运行 {len(loaded)} 份，缺少 {sorted(missing)}")

    def test_arrays(self):
        self.assertEqual(solve(1).twoSum([2, 7, 11], 9), [0, 1])
        self.assertEqual(solve(1).twoSum([3, 3], 6), [0, 1])
        grouped = solve(49).groupAnagrams(["tea", "eat", "ab", "a", ""])
        self.assertCountEqual([sorted(g) for g in grouped], [["eat", "tea"], ["ab"], ["a"], [""]])
        self.assertEqual(solve(128).longestConsecutive([4, 2, 1, 3, 2, 8]), 4)
        a = [0, 1, 0, 3, 12]
        solve(283).moveZeroes(a)
        self.assertEqual(a, [1, 3, 12, 0, 0])
        self.assertEqual(solve(11).maxArea([1, 8, 6, 2, 5, 4, 8, 3, 7]), 49)
        self.assertCountEqual(solve(15).threeSum([-1, 0, 1, 2, -1, -4]), [[-1, -1, 2], [-1, 0, 1]])
        self.assertEqual(solve(15).threeSum([0] * 4), [[0, 0, 0]])
        self.assertEqual(solve(42).trap([4, 2, 0, 3, 2, 5]), 9)
        self.assertEqual(solve(42).trap([2, 1]), 0)
        self.assertEqual(solve(3).lengthOfLongestSubstring("abba"), 2)
        self.assertEqual(solve(3).lengthOfLongestSubstring(""), 0)
        self.assertEqual(solve(438).findAnagrams("cbaebabacd", "abc"), [0, 6])
        self.assertEqual(solve(560).subarraySum([0, 0, 0], 0), 6)
        self.assertEqual(solve(239).maxSlidingWindow([1, 3, -1, -3, 5, 3, 6, 7], 3), [3, 3, 5, 5, 6, 7])
        self.assertEqual(solve(76).minWindow("ADOBECODEBANC", "ABC"), "BANC")
        self.assertEqual(solve(76).minWindow("a", "aa"), "")
        self.assertEqual(solve(53).maxSubArray([-5, -1, -4]), -1)
        self.assertEqual(solve(56).merge([[2, 4], [1, 2], [6, 8]]), [[1, 4], [6, 8]])
        a = [1, 2, 3, 4]
        solve(189).rotate(a, 6)
        self.assertEqual(a, [3, 4, 1, 2])
        self.assertEqual(solve(238).productExceptSelf([1, 0, -2]), [0, -2, 0])
        self.assertEqual(solve(41).firstMissingPositive([3, 4, -1, 1]), 2)
        self.assertEqual(solve(41).firstMissingPositive([1, 1]), 2)

    def test_matrix(self):
        a = [[1, 0, 3], [4, 5, 6], [0, 8, 9]]
        solve(73).setZeroes(a)
        self.assertEqual(a, [[0, 0, 0], [0, 0, 6], [0, 0, 0]])
        self.assertEqual(solve(54).spiralOrder([[1, 2, 3], [4, 5, 6]]), [1, 2, 3, 6, 5, 4])
        self.assertEqual(solve(54).spiralOrder([[1], [2]]), [1, 2])
        a = [[1, 2], [3, 4]]
        solve(48).rotate(a)
        self.assertEqual(a, [[3, 1], [4, 2]])
        self.assertTrue(solve(240).searchMatrix([[1, 4], [2, 5]], 2))
        self.assertFalse(solve(240).searchMatrix([[1, 4], [2, 5]], 3))

    def test_lists(self):
        tail = chain(8, 9)
        self.assertIs(solve(160).getIntersectionNode(ListNode(1, tail), tail), tail)
        self.assertIsNone(solve(160).getIntersectionNode(chain(1), chain(1)))
        self.assertEqual(values(solve(206).reverseList(chain(1, 2, 3))), [3, 2, 1])
        for a, expected in [([1, 2, 1], True), ([1, 2, 2, 1], True), ([1, 2], False)]:
            head = chain(*a)
            self.assertEqual(solve(234).isPalindrome(head), expected)
            self.assertEqual(values(head), a)
        head = chain(3, 2, 0, -4)
        self.assertFalse(solve(141).hasCycle(head))
        self.assertIsNone(solve(142).detectCycle(head))
        head.next.next.next.next = head.next
        self.assertTrue(solve(141).hasCycle(head))
        self.assertIs(solve(142).detectCycle(head), head.next)
        self.assertEqual(values(solve(21).mergeTwoLists(chain(1, 3), chain(1, 2))), [1, 1, 2, 3])
        self.assertEqual(values(solve(2).addTwoNumbers(chain(9, 9), chain(1))), [0, 0, 1])
        self.assertEqual(values(solve(19).removeNthFromEnd(chain(1, 2), 2)), [2])
        self.assertEqual(values(solve(24).swapPairs(chain(1, 2, 3))), [2, 1, 3])
        self.assertEqual(values(solve(25).reverseKGroup(chain(1, 2, 3, 4, 5), 3)), [3, 2, 1, 4, 5])
        a = Node(1, Node(2))
        a.random, a.next.random = a.next, a
        b = solve(138).copyRandomList(a)
        self.assertIsNot(a, b)
        self.assertIsNot(a.next, b.next)
        self.assertEqual(values(b), [1, 2])
        self.assertIs(b.random, b.next)
        self.assertIs(b.next.random, b)
        self.assertEqual(values(solve(148).sortList(chain(4, 3, -1, 2))), [-1, 2, 3, 4])
        lists = [chain(1, 4), None, chain(1, 2)]
        self.assertEqual(values(solve(23).mergeKLists(lists)), [1, 1, 2, 4])
        cache = example(146, "LRUCache")(2)
        cache.put(1, 10)
        cache.put(2, 20)
        self.assertEqual(cache.get(1), 10)
        cache.put(3, 30)
        self.assertEqual(cache.get(2), -1)
        cache.put(1, 11)
        self.assertEqual(cache.get(1), 11)

    def test_trees(self):
        t = TreeNode
        root = t(4, t(2, t(1), t(3)), t(5))
        order = [1, 2, 3, 4, 5]
        self.assertEqual(solve(94).inorderTraversal(root), order)
        self.assertEqual(solve(104).maxDepth(root), 3)
        self.assertEqual(solve(226).invertTree(t(2, t(1), t(3))).left.val, 3)
        self.assertTrue(solve(101).isSymmetric(t(1, t(2), t(2))))
        self.assertFalse(solve(101).isSymmetric(root))
        self.assertEqual(solve(543).diameterOfBinaryTree(root), 3)
        self.assertEqual(solve(102).levelOrder(root), [[4], [2, 5], [1, 3]])
        bst = solve(108).sortedArrayToBST(order)
        self.assertEqual(solve(94).inorderTraversal(bst), order)
        self.assertEqual(solve(104).maxDepth(bst), 3)
        self.assertTrue(solve(98).isValidBST(bst))
        self.assertFalse(solve(98).isValidBST(t(5, t(1), t(8, t(4)))))
        self.assertEqual(solve(230).kthSmallest(root, 3), 3)
        self.assertEqual(solve(199).rightSideView(root), [4, 5, 3])
        pre = [4, 2, 1, 3, 5]
        tree = solve(105).buildTree(pre, order)
        self.assertEqual(solve(102).levelOrder(tree), [[4], [2, 5], [1, 3]])
        solve(114).flatten(tree)
        for x in pre:
            self.assertEqual(tree.val, x)
            self.assertIsNone(tree.left)
            tree = tree.right
        self.assertIsNone(tree)
        self.assertEqual(solve(437).pathSum(t(0, t(0), t(0)), 0), 5)
        self.assertIs(solve(236).lowestCommonAncestor(root, root.left.left, root.left.right), root.left)
        self.assertEqual(solve(124).maxPathSum(root), 14)
        self.assertEqual(solve(124).maxPathSum(t(-3)), -3)

    def test_graphs(self):
        grid = [list(row) for row in ["110", "010", "101"]]
        self.assertEqual(solve(200).numIslands(grid), 3)
        self.assertEqual(solve(994).orangesRotting([[2, 1, 1], [1, 1, 0], [0, 1, 1]]), 4)
        self.assertEqual(solve(994).orangesRotting([[2, 0, 1]]), -1)
        self.assertEqual(solve(994).orangesRotting([[0, 2]]), 0)
        self.assertTrue(solve(207).canFinish(3, [[1, 0], [2, 1]]))
        self.assertFalse(solve(207).canFinish(2, [[1, 0], [0, 1]]))
        trie = example(208, "Trie")()
        trie.insert("apple")
        self.assertTrue(trie.search("apple"))
        self.assertTrue(trie.startsWith("app"))
        self.assertFalse(trie.search("app"))
        trie.insert("app")
        self.assertTrue(trie.search("app"))
        self.assertFalse(trie.startsWith("apx"))

    def test_backtracking(self):
        self.assertCountEqual(map(tuple, solve(46).permute([1, 2, 3])), permutations([1, 2, 3]))
        self.assertCountEqual(solve(78).subsets([1, 2]), [[], [1], [2], [1, 2]])
        self.assertEqual(solve(17).letterCombinations(""), [])
        self.assertCountEqual(solve(17).letterCombinations("29"), [x + y for x in "abc" for y in "wxyz"])
        self.assertCountEqual(solve(39).combinationSum([7, 2, 6, 3], 7), [[7], [2, 2, 3]])
        self.assertCountEqual(solve(22).generateParenthesis(3), ["((()))", "(()())", "(())()", "()(())", "()()()"])
        original = ["ABCE", "SFCS", "ADEE"]
        board = list(map(list, original))
        for word, expected in [("ABCCED", True), ("ABCB", False), ("SEE", True)]:
            self.assertEqual(solve(79).exist(board, word), expected)
            self.assertEqual(board, list(map(list, original)))
        self.assertCountEqual(solve(131).partition("aab"), [["a", "a", "b"], ["aa", "b"]])
        self.assertCountEqual(solve(51).solveNQueens(4), [
            [".Q..", "...Q", "Q...", "..Q."], ["..Q.", "Q...", "...Q", ".Q.."],
        ])

    def test_binary_search(self):
        self.assertEqual(solve(35).searchInsert([1, 3, 5], 2), 1)
        self.assertEqual(solve(35).searchInsert([1, 3, 5], 7), 3)
        self.assertTrue(solve(74).searchMatrix([[1, 2], [5, 6]], 5))
        self.assertFalse(solve(74).searchMatrix([[1, 2], [5, 6]], 4))
        self.assertEqual(solve(34).searchRange([1, 2, 2], 2), [1, 2])
        self.assertEqual(solve(34).searchRange([], 1), [-1, -1])
        for i in range(7):
            nums = list(range(i, 7)) + list(range(i))
            self.assertEqual(solve(153).findMin(nums), 0)
            for target in range(-1, 8):
                expected = nums.index(target) if target in nums else -1
                self.assertEqual(solve(33).search(nums, target), expected)
        self.assertEqual(solve(4).findMedianSortedArrays([1, 3], [2]), 2)
        self.assertEqual(solve(4).findMedianSortedArrays([], [1, 4]), 2.5)
        self.assertEqual(solve(4).findMedianSortedArrays([2, 2], [2, 2]), 2)

    def test_stacks_heaps(self):
        self.assertTrue(solve(20).isValid("()[]{}"))
        self.assertFalse(solve(20).isValid("([)]"))
        self.assertFalse(solve(20).isValid("]"))
        stack = example(155, "MinStack")()
        for x in [-2, 0, -3, -3]:
            stack.push(x)
        stack.pop()
        self.assertEqual(stack.getMin(), -3)
        stack.pop()
        self.assertEqual((stack.top(), stack.getMin()), (0, -2))
        self.assertEqual(solve(394).decodeString("a3[b2[c]]10[d]"), "abccbccbcc" + "d" * 10)
        self.assertEqual(solve(739).dailyTemperatures([70, 70, 71, 70]), [2, 1, 0, 0])
        self.assertEqual(solve(84).largestRectangleArea([2, 1, 5, 6, 2, 3]), 10)
        self.assertEqual(solve(84).largestRectangleArea([2, 2, 2]), 6)
        self.assertEqual(solve(215).findKthLargest([3, 2, 3, 1], 2), 3)
        self.assertCountEqual(solve(347).topKFrequent([1, 2, 3, 2, 1, 1], 2), [1, 2])
        med = example(295, "MedianFinder")()
        for x, expected in [(1, 1), (2, 1.5), (-1, 1), (2, 1.5)]:
            med.addNum(x)
            self.assertEqual(med.findMedian(), expected)

    def test_greedy_dp(self):
        self.assertEqual(solve(121).maxProfit([7, 1, 5, 3, 6, 4]), 5)
        self.assertEqual(solve(121).maxProfit([9, 8, 7]), 0)
        self.assertTrue(solve(55).canJump([2, 3, 1, 1, 4]))
        self.assertFalse(solve(55).canJump([3, 2, 1, 0, 4]))
        self.assertEqual(solve(45).jump([2, 3, 1, 1, 4]), 2)
        self.assertEqual(solve(45).jump([0]), 0)
        self.assertEqual(solve(763).partitionLabels("ababcbacadefegdehijhklij"), [9, 7, 8])
        self.assertEqual(solve(70).climbStairs(5), 8)
        self.assertEqual(solve(118).generate(4), [[1], [1, 1], [1, 2, 1], [1, 3, 3, 1]])
        self.assertEqual(solve(198).rob([2, 7, 9, 3, 1]), 12)
        self.assertEqual(solve(279).numSquares(12), 3)
        self.assertEqual(solve(322).coinChange([1, 2, 5], 11), 3)
        self.assertEqual(solve(322).coinChange([2], 3), -1)
        self.assertEqual(solve(322).coinChange([2], 0), 0)
        self.assertTrue(solve(139).wordBreak("leetcode", ["leet", "code"]))
        self.assertFalse(solve(139).wordBreak("catsandog", ["cats", "dog", "sand", "and", "cat"]))
        self.assertEqual(solve(300).lengthOfLIS([10, 9, 2, 5, 3, 7, 101, 18]), 4)
        self.assertEqual(solve(300).lengthOfLIS([7, 7]), 1)
        self.assertEqual(solve(152).maxProduct([-2, 3, -4]), 24)
        self.assertEqual(solve(152).maxProduct([-2, 0, -1]), 0)
        self.assertTrue(solve(416).canPartition([1, 5, 11, 5]))
        self.assertFalse(solve(416).canPartition([1, 2, 5]))
        self.assertEqual(solve(32).longestValidParentheses(")()())"), 4)
        self.assertEqual(solve(32).longestValidParentheses(""), 0)
        self.assertEqual(solve(62).uniquePaths(3, 7), 28)
        self.assertEqual(solve(64).minPathSum([[1, 3, 1], [1, 5, 1], [4, 2, 1]]), 7)
        self.assertEqual(solve(5).longestPalindrome("cbbd"), "bb")
        self.assertIn(solve(5).longestPalindrome("babad"), ("bab", "aba"))
        self.assertEqual(solve(1143).longestCommonSubsequence("abcde", "ace"), 3)
        self.assertEqual(solve(72).minDistance("horse", "ros"), 3)
        self.assertEqual(solve(72).minDistance("", "abc"), 3)

    def test_other(self):
        self.assertEqual(solve(136).singleNumber([4, 1, 2, 1, 2]), 4)
        self.assertEqual(solve(169).majorityElement([2, 2, 1, 1, 1, 2, 2]), 2)
        a = [2, 0, 2, 1, 1, 0]
        solve(75).sortColors(a)
        self.assertEqual(a, [0, 0, 1, 1, 2, 2])
        perms = sorted(set(permutations([1, 1, 2, 3])))
        for i, items in enumerate(perms):
            a = list(items)
            solve(31).nextPermutation(a)
            self.assertEqual(tuple(a), perms[(i + 1) % len(perms)])
        a = [1, 3, 4, 2, 2]
        self.assertEqual(solve(287).findDuplicate(a), 2)
        self.assertEqual(a, [1, 3, 4, 2, 2])

    def test_first_numbers(self):
        self.assertEqual(solve(6).convert("1234567", 3), "1524637")
        self.assertEqual(solve(6).convert("abc", 1), "abc")
        for x, y in [(-120, -21), (1534236469, 0), (-2147483648, 0), (1463847412, 2147483641)]:
            self.assertEqual(solve(7).reverse(x), y)
        for s, num in [("  -042x", -42), ("+-9", 0), ("9" * 50, 2147483647), ("-2147483649", -2147483648)]:
            self.assertEqual(solve(8).myAtoi(s), num)
        for x in [0, 1221, 12321, -121, 10]:
            self.assertEqual(solve(9).isPalindrome(x), str(x) == str(x)[::-1])
        self.assertTrue(solve(10).isMatch("aab", "c*a*b"))
        self.assertTrue(solve(10).isMatch("", "a*"))
        self.assertFalse(solve(10).isMatch("aa", "a"))
        self.assertEqual(solve(12).intToRoman(1994), "MCMXCIV")
        for i in range(1, 4000):
            self.assertEqual(solve(13).romanToInt(solve(12).intToRoman(i)), i)
        self.assertEqual(solve(14).longestCommonPrefix(["flower", "flow", "flight"]), "fl")
        self.assertEqual(solve(16).threeSumClosest([-1, 2, 1, -4], 1), 2)
        self.assertEqual(solve(18).fourSum([2] * 5, 8), [[2] * 4])
        self.assertCountEqual(solve(18).fourSum([1, 0, -1, 0, -2, 2], 0),
                              [[-2, -1, 1, 2], [-2, 0, 0, 2], [-1, 0, 0, 1]])
        a = [1, 1, 2, 2, 3]
        self.assertEqual(a[:solve(26).removeDuplicates(a)], [1, 2, 3])
        a = [3, 2, 2, 3]
        self.assertEqual(a[:solve(27).removeElement(a, 3)], [2, 2])
        for s, p in [("ababc", "abc"), ("aaaab", "aab"), ("test", "abc")]:
            self.assertEqual(solve(28).strStr(s, p), s.find(p))
        low = -2147483648
        for a in [low, -7, 0, 23, 2147483647]:
            for b in [low, -3, -1, 1, 3, 2147483647]:
                self.assertEqual(solve(29).divide(a, b), min(2147483647, int(a / b)))
        self.assertCountEqual(solve(30).findSubstring("barfoobar", ["bar", "foo"]), [0, 3])
        self.assertCountEqual(solve(30).findSubstring("aaaaaa", ["aa", "aa"]), [0, 1, 2])

    def test_first_grids(self):
        board = list(map(list, ["53..7....", "6..195...", ".98....6.", "8...6...3", "4..8.3..1",
                                "7...2...6", ".6....28.", "...419..5", "....8..79"]))
        self.assertTrue(solve(36).isValidSudoku(board))
        solve(37).solveSudoku(board)
        self.assertEqual(["".join(row) for row in board], [
            "534678912", "672195348", "198342567", "859761423", "426853791", "713924856",
            "961537284", "287419635", "345286179",
        ])
        board[0][0] = "3"
        self.assertFalse(solve(36).isValidSudoku(board))
        self.assertEqual(solve(38).countAndSay(4), "1211")
        self.assertCountEqual(solve(40).combinationSum2([1, 1, 2, 3], 4), [[1, 3], [1, 1, 2]])
        for x, y in [(0, 99), (12, 34), (123456789, 987654321)]:
            self.assertEqual(solve(43).multiply(str(x), str(y)), str(x * y))
        self.assertTrue(solve(44).isMatch("adceb", "*a*b"))
        self.assertTrue(solve(44).isMatch("", "**"))
        self.assertFalse(solve(44).isMatch("acdcb", "a*c?b"))
        self.assertCountEqual(solve(47).permuteUnique([1, 1, 2]), [[1, 1, 2], [1, 2, 1], [2, 1, 1]])
        for x, n in [(2.0, -3), (3.0, 0), (-2.0, 7), (1.0, -2147483648)]:
            self.assertAlmostEqual(solve(50).myPow(x, n), x ** n)
        self.assertEqual(solve(52).totalNQueens(8), 92)
        self.assertEqual(solve(57).insert([[1, 3], [6, 9]], [3, 6]), [[1, 9]])
        self.assertEqual(solve(57).insert([], [3, 6]), [[3, 6]])
        self.assertEqual(solve(58).lengthOfLastWord("  one three  "), 5)
        for n in range(1, 7):
            self.assertEqual(solve(54).spiralOrder(solve(59).generateMatrix(n)), list(range(1, n * n + 1)))
        for i, p in enumerate(permutations("1234"), 1):
            self.assertEqual(solve(60).getPermutation(4, i), "".join(p))
        self.assertEqual(values(solve(61).rotateRight(chain(1, 2, 3, 4, 5), 7)), [4, 5, 1, 2, 3])
        self.assertEqual(solve(63).uniquePathsWithObstacles([[0, 0, 0], [0, 1, 0], [0, 0, 0]]), 2)
        self.assertEqual(solve(63).uniquePathsWithObstacles([[1]]), 0)

    def test_first_strings_lists(self):
        for s in ["1.", ".1", "-3.5e+2", "+6E-1", "0"]:
            self.assertTrue(solve(65).isNumber(s))
        for s in ["-.", "2e+", "1e2.3", "6 8", " 1", "1..", "E2", "5e1e2"]:
            self.assertFalse(solve(65).isNumber(s))
        self.assertEqual(solve(66).plusOne([9, 9]), [1, 0, 0])
        self.assertEqual(solve(67).addBinary("11", "1"), "100")
        words = ["ab", "c", "de", "longword", "xy", "z"]
        self.assertEqual(solve(68).fullJustify(words, 8), ["ab  c de", "longword", "xy z    "])
        for x in [0, 1, 8, 9, 2147483647]:
            self.assertEqual(solve(69).mySqrt(x), int(x ** .5))
        self.assertEqual(solve(71).simplifyPath("/../a//b/./../.../"), "/a/...")
        self.assertEqual(len(solve(77).combine(4, 2)), 6)
        self.assertEqual(solve(77).combine(3, 3), [[1, 2, 3]])
        a = [1, 1, 1, 2, 2, 3]
        self.assertEqual(a[:solve(80).removeDuplicates(a)], [1, 1, 2, 2, 3])
        self.assertTrue(solve(81).search([1, 0, 1, 1, 1], 0))
        self.assertFalse(solve(81).search([1, 1, 1], 0))
        a = [1, 1, 1, 2, 3, 3, 4]
        self.assertEqual(values(solve(82).deleteDuplicates(chain(*a))), [2, 4])
        self.assertEqual(values(solve(83).deleteDuplicates(chain(*a))), [1, 2, 3, 4])
        self.assertEqual(solve(85).maximalRectangle(list(map(list, ["1011", "1111"]))), 4)
        self.assertEqual(values(solve(86).partition(chain(1, 4, 3, 2, 5, 2), 3)), [1, 2, 2, 4, 3, 5])
        self.assertTrue(solve(87).isScramble("great", "rgeat"))
        self.assertFalse(solve(87).isScramble("abcde", "caebd"))
        a = [1, 2, 3, 0, 0, 0]
        solve(88).merge(a, 3, [2, 5, 6], 3)
        self.assertEqual(a, [1, 2, 2, 3, 5, 6])
        code = solve(89).grayCode(5)
        self.assertEqual(code[0], 0)
        self.assertCountEqual(code, range(32))
        self.assertTrue(all(bin(x ^ y).count("1") == 1 for x, y in zip(code, code[1:] + code[:1])))
        self.assertCountEqual(solve(90).subsetsWithDup([2, 2, 1]), [[], [1], [2], [1, 2], [2, 2], [1, 2, 2]])
        for s, ways in [("126", 3), ("06", 0), ("10", 1), ("100", 0)]:
            self.assertEqual(solve(91).numDecodings(s), ways)
        self.assertEqual(values(solve(92).reverseBetween(chain(1, 2, 3, 4, 5), 2, 4)), [1, 4, 3, 2, 5])
        self.assertCountEqual(solve(93).restoreIpAddresses("25525511135"), ["255.255.11.135", "255.255.111.35"])
        self.assertEqual(solve(93).restoreIpAddresses("0000"), ["0.0.0.0"])

    def test_first_trees_dp(self):
        def shape(t):
            return (t.val, shape(t.left), shape(t.right)) if t else None

        trees = solve(95).generateTrees(3)
        self.assertEqual(len(set(map(shape, trees))), 5)
        for tree in trees:
            self.assertEqual(solve(94).inorderTraversal(tree), [1, 2, 3])
        self.assertEqual(solve(96).numTrees(3), 5)
        self.assertTrue(solve(97).isInterleave("aabcc", "dbbca", "aadbbcbcac"))
        self.assertTrue(solve(97).isInterleave("", "", ""))
        self.assertFalse(solve(97).isInterleave("aabcc", "dbbca", "aadbbbaccc"))
        t = TreeNode
        root = t(2, t(3), t(1))
        solve(99).recoverTree(root)
        self.assertTrue(solve(100).isSameTree(root, t(2, t(1), t(3))))
        self.assertFalse(solve(100).isSameTree(t(2, t(3)), t(2, None, t(3))))


if __name__ == "__main__":
    unittest.main(verbosity=2)
