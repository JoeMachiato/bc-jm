main() {
    auto i, j, k, s1, s2, s3, s4, s5;

    i = 0;
    s1 = 0;
    while (i < 10) {
        if (i == 5) break;
        s1 =+ i;
        i++;
    } 

    i = 0;
    s2 = 0;
    while (i < 10) {
        i++;
        if (i % 2 != 0) continue;
        s2 =+ i;
    }

    i = 0;
    s3 = 0;
    while (i < 4) {
        j = 0;
        while (j < 10) {
            if (j == 3) break;
            s3 =+ 1;
            j++;
        }
        i++;
    }

    i = 0;
    s4 = 0;
    while (i < 5) {
        i++;
        if (i == 2) continue;
        if (i == 5) break;
        j = 0;
        while (j < 4) {
            j++;
            if (j == 2) continue;
            s4 =+ j;
        }
    }

    k = 0;
    s5 = 0;
    while (1) {
        k++;
        if (k < 4) {
            s5 =+ k;
            continue;
        }
        break;
    }

    return(s1 + s2 + s3 + s4 + s5 + k);
}