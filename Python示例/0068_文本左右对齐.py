class Solution:
    def fullJustify(self, words, maxWidth):
        ans = []
        i, n = 0, len(words)
        while i < n:
            j, letters = i, 0
            # 每个间隔先预留一个空格
            while j < n:
                if letters + len(words[j]) + j - i > maxWidth:
                    break
                letters += len(words[j])
                j += 1
            gaps = j - i - 1
            if j == n or gaps == 0:
                line = " ".join(words[i:j])
                ans.append(line.ljust(maxWidth))
            else:
                spaces = maxWidth - letters
                base, extra = divmod(spaces, gaps)
                parts = [words[i]]
                for k in range(gaps):
                    # 左边的间隔优先多拿一个空格
                    parts.append(" " * (base + (k < extra)))
                    parts.append(words[i + k + 1])
                ans.append("".join(parts))
            i = j
        return ans
