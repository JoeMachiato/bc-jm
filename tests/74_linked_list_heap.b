push_front(head_ptr, val, weight) {
    extrn malloc;
    auto node;
    node = malloc(24);
    node[0] = val;
    node[1] = *head_ptr;
    node[2] = weight;
    *head_ptr = node;
}

reverse_list(head_ptr) {
    auto prev, cur, nxt;
    prev = 0;
    cur = *head_ptr;
    while (cur != 0) {
        nxt = cur[1];
        cur[1] = prev;
        prev = cur;
        cur = nxt;
    }
    *head_ptr = prev;
}

free_list(head) {
    extrn free;
    auto cur, nxt;
    cur = head;
    while (cur != 0) {
        nxt = cur[1];
        free(cur);
        cur = nxt;
    }
}

main() {
    auto head, cur, pos, sum;
    head = 0;

    push_front(&head, 10, 1);
    push_front(&head, 20, 2);
    push_front(&head, 30, 3);
    push_front(&head, 40, 4);

    reverse_list(&head);

    cur = head;
    pos = 1;
    sum = 0;
    while (cur != 0) {
        sum = sum + (cur[0] / 10) * cur[2] * pos;
        pos = pos + 1;
        cur = cur[1];
    }

    free_list(head);
    return(sum);
}
