package main
import("testing";"time")
func TestNext(t *testing.T){a:=time.Date(2026,11,30,8,0,0,0,time.Local);if !next(Task{At:a,Repeat:1},a).Equal(a.AddDate(0,0,1)){t.Fatal("daily")};if !next(Task{At:a,Repeat:2},a).Equal(a.AddDate(0,0,7)){t.Fatal("weekly")};if !next(Task{At:a},a).IsZero(){t.Fatal("once")};if valid(Task{At:a},a)==nil{t.Fatal("past")}}
