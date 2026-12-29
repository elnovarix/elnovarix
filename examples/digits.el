fn main() {
  var count = 3;
  loop count > 0 {
    let digit = 48 + count;
    put digit;
    set count = count - 1;
  }
  put 10;
  ret 0;
}
