(* first program, factorial of x *)
let fac n =
  let rec fac' n acc =
    match n with
      0 -> acc
    | 1 -> acc
    | _ -> fac' (n - 1) (n * acc)
  in fac' n 1
in

(* second program, fibonacci sequence of x *)
let fib n =
  let rec fib' n prev curr =
    match n with
      0 -> prev
    | 1 -> curr
    | _ -> fib' (n - 1) curr (prev + curr)
  in (fib' n 0 1)
in echo (fib 10 == 55)
