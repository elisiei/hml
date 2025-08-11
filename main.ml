(* program #1, factorial of 5 *)
let rec fac x =
  if x <= 1 then 1
  else x * fac (x - 1) in
echo (fac 5 == 120) (* should be 120 *)

(* program #2, fibonacci of 10 *)
let rec fib x =
  if x <= 1 then x
  else fib (x - 1) + fib (x - 2) in
echo (fib 10 == 55) (* should be 55 *)
