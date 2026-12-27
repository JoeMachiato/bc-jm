classify(x) {
    auto r;
    r = 0;
    switch (x) {
        default:
            r = 99;
            break;
        case -1:
            r = 3;
            break;
        case 'a':
            r = 17;
            break;
        case 1:
        case 2:
            r =+ 5;
        case 3:
            r =+ 7;
            break;
    }
    return(r);
}

main() {
    extrn classify;
    auto i, r1, r2, r3, r4, r5, r6, r7, x;

    r1 = classify(-1);
    r2 = classify('a');
    r3 = classify(1);
    r4 = classify(3);
    r5 = classify(42) - 90;

    x = 2;
    r6 = 0;
    switch x {
        case 1: r6 = 100; break;
        case 2: r6 = 11; break;
    }
    switch (99) {
        case 1: r6 =+ 100; break;
    }

    r7 = 0;
    i = 0;
    while (i < 4) {
        i++;
        switch (i) {
            case 1:
                switch (i) {
                    case 1: r7 =+ 4; break;
                    case 2: r7 =+ 100; break;
                }
                r7 =+ 6;
                break;
            case 2:
                continue;
            case 3:
                r7 =+ 20;
                break;
            default:
                r7 =+ 30;
                break;
        }
        r7 =+ 1;
    }

    return(r1 + r2 + r3 + r4 + r5 + r6 + r7);
}