#! /bin/bash
name="Rasmi"
num=10
today=`date`
echo "Enter 1st number:"
read n1

echo "Enter 2nd number:"
read n2

sum=$((n1 + n2))
difference=$((n1 - n2))
product=$((n1 * n2))
quotient=$((n1 / n2))
modulus=$((n1 % n2))

echo "sum is : $sum"
echo "difference is : $difference"
echo "product is: $product"
echo "quotient is : $quotient"
echo "modulus is : $modulus"
echo "name is : $name"
echo "number is: $num"
echo "today is : $today"
