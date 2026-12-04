def fits(input: str, sub: str) -> bool:
    for offset in range(len(sub)):
        input_l = list(input)
        sub_l = list(sub)
        for i in range(len(input)):
            a = input_l[i]
            b = sub_l[(i + offset) % len(sub)]

            if a == "?" and b == "?":
                continue
            if a == "?":
                input_l[i] = b
                continue
            if b == "?":
                sub_l[(i + offset) % len(sub)] = a
                continue
            if a != b:
                break
        else:
            return True
    return False


def comp(input: str) -> int:
    if len(input) == input.count("?"):
        return 1
    mn = len(input)
    for i in range(len(input)):
        for l in range(1, len(input) - i + 1):
            sub = input[i : i + l]
            if len(sub) == sub.count("?"):
                continue
            if fits(input, sub):
                mn = min(mn, l)
                # print("match", sub)
    return mn


c = 0
with open("days/04.txt") as f:
    for i, line in enumerate(f):
        line = line.strip()
        if line == "":
            continue
        c += comp(line)

print("p1:", c)  # sol1: 13704

# print(comp("rgbrgbrgbr"))
# print(comp("?rv"))
# print(comp("o??v???y"))
# print(comp("??bg?v??"))
# print(comp("??b?????"))
# print(comp("???"))


# print(comp("????????"))
# print("\n".join(list(combinator("?v??"))))


# print(fits("??bg?v??", "?v??"))
# print(fits("??bg?v??", "??b"))

"""

??bg?v??

?v??

?v???v???v??
??bg?v??

??bg??bg
??bg?v??

?vbg?vb ?v???v??
?vbg?v??

??b??b??b??b
??bg?v??

"""
