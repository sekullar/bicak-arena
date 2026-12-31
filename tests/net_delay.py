"""Passes the messages between a guest and the host on with a delay: net_delay.py LISTEN_PORT HOST_PORT ROUND_TRIP_MS SECONDS"""
import heapq
import select
import socket
import sys
import time

listen, host, trip, seconds = (float(word) for word in sys.argv[1:5])
half = trip / 2000.0
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", int(listen)))
back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
back.bind(("127.0.0.1", 0))
guest = None
waiting = []
count = 0
end = time.perf_counter() + seconds
while time.perf_counter() < end:
    pause = max(waiting[0][0] - time.perf_counter(), 0.0) if waiting else 0.05
    ready, _, _ = select.select([front, back], [], [], min(pause, 0.05))
    now = time.perf_counter()
    for line in ready:
        try:
            data, sender = line.recvfrom(65536)
        except ConnectionResetError:
            continue
        if line is front:
            guest = sender
        count += 1
        heapq.heappush(waiting, (now + half, count, line is front, data))
    while waiting and waiting[0][0] <= time.perf_counter():
        _, _, to_host, data = heapq.heappop(waiting)
        if to_host:
            back.sendto(data, ("127.0.0.1", int(host)))
        elif guest is not None:
            front.sendto(data, guest)
