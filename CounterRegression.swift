import Foundation
@main struct CounterRegression {
 static func main() {
  var checks=0
  func ck(_ condition: Bool,_ name:String) { checks += 1; if !condition { print("FAIL \(name)"); exit(1) } }
  let focus="mCurrentFocus=Window{abc u0 NotificationShade fixture title}"
  func node(_ id:String,_ cls:String,focused:Bool=false,focusable:Bool=false,desc:String="",bounds:String="[0,0][1260,2800]",children:String="",extra:String="") -> String {
   return "<node package=\"com.android.systemui\" resource-id=\"com.android.systemui:id/\(id)\" class=\"\(cls)\" enabled=\"true\" password=\"false\" focused=\"\(focused)\" focusable=\"\(focusable)\" clickable=\"false\" text=\"\" content-desc=\"\(desc)\" bounds=\"\(bounds)\"\(extra)>\(children)</node>"
  }
  let bg=(1...6).map { i in node("password\(i)bg","android.widget.FrameLayout",bounds:"[\(100+i*100),900][\(150+i*100),950]") }
  func slots(_ count:Int,missing:Int?=nil)->String { return (1...6).map { i in
   if i <= count || i == missing { return bg[i-1] }
   return node("password\(i)","android.widget.FrameLayout",bounds:"[\(100+i*100),900][\(150+i*100),950]",children:bg[i-1])
  }.joined() }
  let keys=(0...9).map { i in node("VivoPinkey\(i)","android.view.ViewGroup",focusable:true,bounds:"[\(100+i%3*300),\(1300+i/3*250)][\(300+i%3*300),\(1500+i/3*250)]").replacingOccurrences(of:"clickable=\"false\"",with:"clickable=\"true\"") }.joined()
  let keyboard=node("vivo_pin_keyboard","android.widget.LinearLayout",bounds:"[0,1200][1260,2400]",children:keys)
  func fixture(_ count:Int=0, parentDesc:String="",counterDesc:String?=nil,missing:Int?=nil,slotOutside:Bool=false,duplicate:Bool=false)->String {
   let group=node("simple_group","android.widget.RelativeLayout",focusable:true,desc:counterDesc ?? "已输入\(count)位",bounds:"[100,850][1000,1000]",children:slotOutside ? "" : slots(count,missing:missing))
   let children=group+(duplicate ? group : "")+(slotOutside ? slots(count) : "")+keyboard
   return "<?xml version=\"1.0\"?><hierarchy>"+node("keyguard_bouncer_container","android.widget.FrameLayout",children:node("keyguard_security_container","android.view.ViewGroup",children:node("vivo_pin_view","android.widget.RelativeLayout",focused:true,focusable:true,desc:parentDesc,children:children)))+"</hierarchy>"
  }
  let base=fixture()
  ck(pinTarget(xml:base,windowText:focus)?.count == 0,"child count0 and complete slots")
  for c in 1...6 { ck(pinTarget(xml:fixture(c),windowText:focus)?.count == c,"child progress \(c)") }
  ck(pinTarget(xml:fixture(parentDesc:"已输入0位"),windowText:focus)?.count == 0,"matching parent child")
  ck(pinTarget(xml:fixture(parentDesc:"已输入1位"),windowText:focus)==nil,"conflicting counts")
  ck(pinTarget(xml:fixture(parentDesc:"unrecognized"),windowText:focus)==nil,"invalid parent not ignored")
  for desc in ["","0","已输入7位","已输入0位 entered 0 digits","已输入100位"] { ck(pinTarget(xml:fixture(counterDesc:desc),windowText:focus)==nil,"malformed child count") }
  ck(pinTarget(xml:fixture(missing:1),windowText:focus)==nil,"count0 missing slot")
  ck(pinTarget(xml:fixture(slotOutside:true),windowText:focus)==nil,"slots outside counter ancestor")
  ck(pinTarget(xml:fixture(duplicate:true),windowText:focus)==nil,"duplicate counter")
  ck(pinTarget(xml:base.replacingOccurrences(of:"id/simple_group",with:"id/unknown_counter"),windowText:focus)==nil,"unknown counter")
  ck(pinTarget(xml:base.replacingOccurrences(of:"[100,850][1000,1000]",with:"[100,1300][1000,1500]"),windowText:focus)==nil,"counter in keyboard")
  let wrongNode=node("simple_group","android.widget.RelativeLayout",focusable:true,desc:"已输入0位",bounds:"[100,850][1000,1000]",children:slots(0))
  ck(pinTarget(xml:base.replacingOccurrences(of:wrongNode,with:wrongNode.replacingOccurrences(of:"package=\"com.android.systemui\"",with:"package=\"arbitrary.app\"")),windowText:focus)==nil,"foreign counter")
  ck(pinTarget(xml:base.replacingOccurrences(of:wrongNode,with:wrongNode.replacingOccurrences(of:"android.widget.RelativeLayout",with:"android.widget.FrameLayout")),windowText:focus)==nil,"wrong counter class")
  ck(pinTarget(xml:base.replacingOccurrences(of:wrongNode,with:wrongNode.replacingOccurrences(of:"focused=\"false\"",with:"focused=\"true\"")),windowText:focus)==nil,"counter steals focus")
  ck(pinTarget(xml:base.replacingOccurrences(of:wrongNode,with:wrongNode.replacingOccurrences(of:"enabled=\"true\"",with:"enabled=\"false\"")),windowText:focus)==nil,"disabled counter")
  ck(pinTarget(xml:base.replacingOccurrences(of:wrongNode,with:wrongNode.replacingOccurrences(of:"clickable=\"false\"",with:"clickable=\"true\"")),windowText:focus)==nil,"clickable counter")
  print("PASS \(checks) counter regression checks")
 }
}
