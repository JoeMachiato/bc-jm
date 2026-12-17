double_all(arr, n) {
    auto i;
    i = 0;
    while (i < n) {
        arr[i] = arr[i] * 2;
        i = i + 1;
    }
}

sum_all(arr, n) {
    auto i, sum;
    i = 0;
    sum = 0;
    while (i < n) {
        sum = sum + arr[i];
        i = i + 1;
    }
    return(sum);
}

main() {
    auto v[4];
    v[0] = 2;
    v[1] = 5;
    v[2] = 7;
    v[3] = 1;
    double_all(v, 4);
    return(sum_all(v, 4));
}
