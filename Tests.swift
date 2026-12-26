import Foundation
@main enum Test {
 static func main() throws {
 let out=fm.temporaryDirectory.appendingPathComponent("hswr-"+UUID().uuidString)
 print(out.path)
 for arg in CommandLine.arguments.dropFirst(){
    let u=URL(fileURLWithPath:arg)
    do {
        let r=try restore(u,to:out)
        print(r.file.path,r.note)
    }catch {print(error.localizedDescription);exit(1)}
 }
 let bad=out.appendingPathComponent("invalid.cwire")
 for b in [Data([0,1]),Data("{}".utf8),Data([0,1])+Data(repeating:0,count:72)]{
    try b.write(to:bad)
    if (try? restore(bad,to:out)) != nil {fatalError()}
 }
 print("PASS")
 }
}
