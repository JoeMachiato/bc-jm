swap(p, q) {
    auto t;
    t = *p;
    *p = *q;
    *q = t;
}

partition(a, lo, hi) {
    auto pivot, i, j;
    pivot = a[hi];
    i = lo;
    j = lo;
    while (j < hi) {
        if (a[j] <= pivot) {
            swap(&a[i], &a[j]);
            i = i + 1;
        }
        j = j + 1;
    }
    swap(&a[i], &a[hi]);
    return(i);
}

qsort(a, lo, hi) {
    auto p;
    if (lo >= hi) return;
    p = partition(a, lo, hi);
    qsort(a, lo, p - 1);
    qsort(a, p + 1, hi);
}

main() {
    auto v[10];
    auto i, sum;

    v[0] = 42;
    v[1] = -5;
    v[2] = 17;
    v[3] = 0;
    v[4] = 99;
    v[5] = -5;
    v[6] = 8;
    v[7] = 23;
    v[8] = 1;
    v[9] = 17;

    qsort(v, 0, 9);

    i = 0;
    sum = 0;
    while (i < 10) {
        sum = sum + v[i];
        if (i < 9) {
            if (v[i] > v[i + 1]) return(1);
        }
        i = i + 1;
    }
    if (sum != 197) return(2);

    return(v[0] + v[4] + v[5] + v[9]);
}