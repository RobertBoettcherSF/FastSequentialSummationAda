--  Differential check of Fast_Sequential_Summation against a sorted-array reference (fixed seed 9001).
--  Values are drawn from a small range so duplicates are common.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with Ada.Numerics.Elementary_Functions;
with Fast_Sequential_Summation; use Fast_Sequential_Summation;

procedure Check_Fast_Summation is
   type U64 is mod 2**64;
   State : U64 := 9001;
   function Rand (N : Positive) return Natural is
   begin
      State := State * 6364136223846793005 + 1442695040888963407;
      return Natural ((State / 2**33) mod U64 (N));
   end Rand;

   Cases, Dup_Cases, Sum_Fails, Mean_Fails, Sd_Fails, Dup_Fails : Natural := 0;
begin
   for Iter in 1 .. 2000 loop
      declare
         N    : constant Positive := 1 + Rand (30);
         V    : array (1 .. N) of Integer;
         T    : BPlusTree;
         Has_Dup : Boolean := False;
         Bad_Sum, Bad_Mean, Bad_Sd : Boolean := False;
         Total : Integer := 0;
      begin
         for I in 1 .. N loop
            V (I) := Rand (25) - 5;
            Insert (T, V (I));
         end loop;
         for I in 1 .. N loop
            for J in I + 1 .. N loop
               if V (I) = V (J) then Has_Dup := True; end if;
            end loop;
         end loop;
         --  sort the reference (insertion sort)
         for I in 2 .. N loop
            declare X : constant Integer := V (I); J : Integer := I - 1;
            begin
               while J >= 1 and then V (J) > X loop V (J + 1) := V (J); J := J - 1; end loop;
               V (J + 1) := X;
            end;
         end loop;
         for L in 1 .. N loop
            Total := 0;
            for R in L .. N loop
               Total := Total + V (R);
               if Compute_Sum (T, L, R) /= Total then Bad_Sum := True; end if;
            end loop;
         end loop;
         declare
            Sum : Long_Float := 0.0; SumSq : Long_Float := 0.0;
            Mean, Var : Long_Float;
         begin
            for X of V loop Sum := Sum + Long_Float (X); SumSq := SumSq + Long_Float (X) ** 2; end loop;
            Mean := Sum / Long_Float (N);
            Var := SumSq / Long_Float (N) - Mean * Mean;
            if abs (Calculate_Mean (T) - Float (Mean)) > 0.001 then Bad_Mean := True; end if;
            if N > 1 and then abs (Calculate_Standard_Deviation (T)
                  - Float (Ada.Numerics.Elementary_Functions.Sqrt (Float (Long_Float'Max (Var, 0.0))))) > 0.01 then
               Bad_Sd := True;
            end if;
         end;
         Cases := Cases + 1;
         if Has_Dup then Dup_Cases := Dup_Cases + 1; end if;
         if Bad_Sum then Sum_Fails := Sum_Fails + 1; end if;
         if Bad_Mean then Mean_Fails := Mean_Fails + 1; end if;
         if Bad_Sd then Sd_Fails := Sd_Fails + 1; end if;
         if (Bad_Sum or Bad_Mean or Bad_Sd) and then Has_Dup then Dup_Fails := Dup_Fails + 1; end if;
      end;
   end loop;
   Put_Line ("cases" & Natural'Image (Cases) & " (with duplicates:" & Natural'Image (Dup_Cases) & ")"
             & " sum mismatches" & Natural'Image (Sum_Fails)
             & " mean mismatches" & Natural'Image (Mean_Fails)
             & " stddev mismatches" & Natural'Image (Sd_Fails)
             & " failing cases that had duplicates" & Natural'Image (Dup_Fails));
   if Sum_Fails + Mean_Fails + Sd_Fails > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Check_Fast_Summation;
