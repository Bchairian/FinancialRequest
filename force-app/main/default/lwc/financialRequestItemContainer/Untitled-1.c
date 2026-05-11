#include <stdio.h>
int main(void)  {
      int a, b, c, prod;
      float avg;
      printf("Enter the value of a: ");
      scanf("%d", &a) ;
      printf("Enter the value of b: ");
      scanf("%d", &b) ;
      printf("Enter the value of c: ");
      scanf("%d", &c) ;
      avg = (float) (a + b + c) / 3.0;
      prod = a * b * c;
      if (a > b){
         printf("Average: %.2f\n", avg);
      }
      else{
         printf("Product: %d\n", prod);
      }
      getchar();
}