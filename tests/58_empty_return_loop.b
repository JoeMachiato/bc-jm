steps 0;

count_until(limit) {
    extrn steps;
    auto i;
    i = 0;
    while (i < 10) {
        if (i == limit) {
            return;
        }
        steps = steps + 1;
        i = i + 1;
    }
    steps = 99;
}

main() {
    extrn steps;
    count_until(6);
    return(steps);
}
