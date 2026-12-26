import Foundation
struct Problem: LocalizedError {
    let errorDescription:String?
    init(_ s:String){errorDescription=s}
}
let fm=FileManager.default
let home=fm.homeDirectoryForCurrentUser
let output=home.appendingPathComponent("Documents/HS Wire Restore")
let library=home.appendingPathComponent("SHOW FILE")
let patches=home.appendingPathComponent("Documents/Resolume Wire/Patches")
struct ResultFile {
    let file:URL
    let note:String
}
func check(_ data:Data) throws {
    guard let d=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
          let p=d["patch"] as? [String:Any], d["formatVersion"] != nil,
          p["nodes"] is [String:Any],p["connections"] is [Any] else {
        throw Problem("Dữ liệu không có cấu trúc patch Wire hợp lệ.")
    }
}
func read(_ url:URL) throws -> Data {
    let v=try url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey])
    guard v.isRegularFile==true,v.isSymbolicLink != true,(v.fileSize ?? 0)<=1_073_741_824 else { throw Problem("Cần tệp thường tối đa 1 GB.") }
    return try Data(contentsOf:url,options:.mappedIfSafe)
}
func safe(_ path:String) -> Bool {
    let parts=path.components(separatedBy:"/")
    return !path.contains("\\") && !path.contains(":") && !path.contains("\0") && parts.allSatisfy{!$0.isEmpty && $0 != "." && $0 != ".." && !$0.hasPrefix(".")}
}
func extract(_ bytes:Data, _ root:URL,_ name:String) throws {
    let invalid=Problem("Gói bị lỗi hoặc phiên bản chưa hỗ trợ.")
    var cursor=2
    func number(_ count:Int)throws->Int {
        guard cursor+count<=bytes.count else {throw invalid}
        var n=0
        for _ in 0..<count {
            guard n<=bytes.count else {throw invalid}
            n=n*256+Int(bytes[cursor]);cursor+=1
        }
        guard n<=bytes.count else {throw invalid}
        return n
    }
    let count=try number(4),length=try number(4)
    guard count>0,count<=50000,length>0 else {throw invalid}
    cursor=64
    var pos=64+((length+63)/64)*64
    var found=false
    for entry in 0..<count {
        let len=try number(2)
        guard cursor+len<=bytes.count,let path=String(data:bytes[cursor..<cursor+len],encoding:.utf8),safe(path) else {throw invalid}
        cursor+=len
        let size=try number(8)
        guard cursor<=64+length,pos+size<=bytes.count else {throw invalid}
        let data=bytes.subdata(in:pos..<pos+size)
        pos+=size
        if entry+1<count {pos=((pos+63)/64)*64}
        let isPatch=path=="patch.wire"
        if isPatch {try check(data);found=true}
        let dest=root.appendingPathComponent(isPatch ? name+".wire" : path)
        try fm.createDirectory(at:dest.deletingLastPathComponent(),withIntermediateDirectories:true)
        try data.write(to:dest,options:.withoutOverwriting)
    }
    guard found,cursor==64+length,pos==bytes.count else {throw invalid}
}
func copySource(_ file:URL,_ folder:URL,_ name:String)throws {
    let data=try read(file)
    try check(data)
    let base=file.deletingLastPathComponent()
    try data.write(to:folder.appendingPathComponent(name+".wire"),options:.withoutOverwriting)
    for dir in ["Resource","Presets"] {
        let src=base.appendingPathComponent(dir)
        guard fm.fileExists(atPath:src.path) else {continue}
        guard src.resolvingSymlinksInPath()==base.resolvingSymlinksInPath().appendingPathComponent(dir,isDirectory:true) || src.resolvingSymlinksInPath().path==base.resolvingSymlinksInPath().appendingPathComponent(dir).path else {throw Problem("Thư mục tài nguyên là liên kết ngoài.")}
        var failure:Error?
        let walk=fm.enumerator(at:src,includingPropertiesForKeys:[.isSymbolicLinkKey],errorHandler:{_,e in failure=e;return false})
        while let u=walk?.nextObject() as? URL {
            if try u.resourceValues(forKeys:[.isSymbolicLinkKey]).isSymbolicLink==true {throw Problem("Tài nguyên chứa liên kết ngoài.")}
        }
        if let e=failure {throw e}
        try fm.copyItem(at:src,to:folder.appendingPathComponent(dir))
    }
}
func paired(_ input:URL,_ data:Data,_ search:URL)throws->URL {
    let missing=Problem("Gói đóng. Chưa thấy bản .wire đi kèm bản biên dịch trùng khớp. Chọn thư mục dự án gốc hoặc xin tác giả bản .wired chỉnh sửa được.")
    var seen=Set<String>()
    func candidate(_ u:URL)->URL? {
        guard ["cwired","cwire"].contains(u.pathExtension.lowercased()),seen.insert(u.path).inserted else {return nil}
        let source=u.deletingPathExtension().appendingPathExtension("wire")
        guard fm.fileExists(atPath:source.path),let other=try? read(u),other==data,let raw=try? read(source),(try? check(raw)) != nil else{return nil}
        return source
    }
    if let s=candidate(input){return s}
    for dir in [search,library,patches] {
        let walk=fm.enumerator(at:dir,includingPropertiesForKeys:[.isRegularFileKey],options:[.skipsHiddenFiles,.skipsPackageDescendants])
        while let u=walk?.nextObject() as? URL {
            if let s=candidate(u){return s}
        }
    }
    throw missing
}
func restore(_ input:URL,search:URL=library,to out:URL=output)throws->ResultFile {
    let name=input.deletingPathExtension().lastPathComponent
    guard safe(name),["wire","wired","cwire","cwired"].contains(input.pathExtension.lowercased()) else {throw Problem("Chọn .cwire, .cwired, .wired hoặc .wire.")}
    let d=try read(input)
    try fm.createDirectory(at:out,withIntermediateDirectories:true)
    let tmp=out.appendingPathComponent("."+UUID().uuidString)
    try fm.createDirectory(at:tmp,withIntermediateDirectories:false)
    defer {try? fm.removeItem(at:tmp)}
    let note:String
    if d.starts(with:[0,1]),d.count>=64 {
        if d[11..<19].allSatisfy({$0==0}) {
            try extract(d,tmp,name)
            note="Đã giải nén gói chỉnh sửa được"
        } else {
            let source=try paired(input,d,search)
            try copySource(source,tmp,name)
            note="Đã sao chép nguồn cạnh gói trùng khớp • "+source.path
        }
    } else {
        try copySource(input,tmp,name)
        note="Đã sao chép nguồn Wire hợp lệ"
    }
    var dest=out.appendingPathComponent(name)
    var i=1
    while fm.fileExists(atPath:dest.path){i+=1;dest=out.appendingPathComponent(name+" (\(i))")}
    try fm.moveItem(at:tmp,to:dest)
    return ResultFile(file:dest.appendingPathComponent(name+".wire"),note:note)
}
