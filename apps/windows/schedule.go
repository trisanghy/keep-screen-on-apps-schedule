package main
import("time";"errors")
type Task struct{ID string; Action int; Path string; At time.Time; Repeat int}
func next(t Task, now time.Time) time.Time {if t.Repeat==0{return time.Time{}};days:=1;if t.Repeat==2{days=7};for !t.At.After(now){t.At=t.At.AddDate(0,0,days)};return t.At}
func valid(t Task, now time.Time) error {if t.Action<0||t.Action>4||t.Repeat<0||t.Repeat>2||!t.At.After(now)||(t.Action<2&&t.Path==""){return errors.New("Invalid schedule")};return nil}
