from collections import deque


class Solution:
    def canFinish(self, numCourses, prerequisites):
        n = numCourses
        after = [[] for _ in range(n)]
        need = [0] * n
        for course, pre in prerequisites:
            after[pre].append(course)
            need[course] += 1

        q = deque(i for i in range(n) if need[i] == 0)
        done = 0
        while q:
            pre = q.popleft()
            done += 1
            for course in after[pre]:
                # 最后一门先修课完成后才能入队
                need[course] -= 1
                if need[course] == 0:
                    q.append(course)
        return done == n
