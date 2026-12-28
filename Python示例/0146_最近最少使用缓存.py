class Entry:
    def __init__(self, key=0, value=0):
        self.key, self.value = key, value
        self.prev = self.next = None


class LRUCache:
    def __init__(self, capacity):
        self.cap = capacity
        self.nodes = {}
        self.head = Entry()
        self.tail = Entry()
        self.head.next = self.tail
        self.tail.prev = self.head

    def _remove(self, node):
        node.prev.next = node.next
        node.next.prev = node.prev

    def _first(self, node):
        # 最近访问的节点放到头部
        node.prev = self.head
        node.next = self.head.next
        node.next.prev = node
        self.head.next = node

    def get(self, key):
        node = self.nodes.get(key)
        if node is None:
            return -1
        self._remove(node)
        self._first(node)
        return node.value

    def put(self, key, value):
        node = self.nodes.get(key)
        if node is None:
            node = Entry(key, value)
            self.nodes[key] = node
        else:
            self._remove(node)
            node.value = value
        self._first(node)
        if len(self.nodes) > self.cap:
            old = self.tail.prev
            self._remove(old)
            del self.nodes[old.key]
