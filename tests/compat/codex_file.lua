-- PC edge cases. Expected columns: missing, nil, empty, Unicode, extra arguments.
local base = file.currentdir()
local dir = base .. '/codex-' .. utils.gen_uuid()
assert(file.mkdir_p(dir))
assert(file.chdir(dir))
local function outcome(f, ...)
    local r = table.pack(pcall(f, ...))
    if not r[1] then return "!" .. tostring(r[2]):gsub("^.-:%d+: ", "") end
    local t = {}
    for i = 2, r.n do
        local v = r[i]
        t[i-1] = type(v) == "boolean" and tostring(v) or type(v)
    end
    return "(" .. table.concat(t, ",") .. ")"
end
local function probe(name, f, ...)
    local expected = {...}
    local actual = {outcome(f), outcome(f,nil), outcome(f,""), outcome(f,"雪"), outcome(f,"雪",nil,nil,nil,nil,"extra")}
    for i, v in ipairs(actual) do
        assert(v == (expected[i] or expected[#expected]), name .. " case " .. i .. " got " .. v)
    end
end

probe("file.appends", file.appends, "!bad argument #1(file_name) to 'file.appends' (string expected, got no value)", "!bad argument #2(data) to 'file.appends' (string expected, got no value)", "!bad argument #2(data) to 'file.appends' (string expected, got no value)", "!bad argument #2(data) to 'file.appends' (string expected, got no value)", "!bad argument #2(data) to 'file.appends' (string expected, got nil)")
probe("file.attrs", file.attrs, "!bad argument #1(path) to 'file.attrs' (string expected, got no value)", "!bad argument #1(path) to 'file.attrs' (string expected, got nil)", "(nil,string,number)")
probe("file.chdir", file.chdir, "!bad argument #1(path) to 'file.chdir' (string expected, got no value)", "!bad argument #1(path) to 'file.chdir' (string expected, got nil)", "(nil,string)")
probe("file.copy", file.copy, "!bad argument #1(src_path) to 'file.copy' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.copy' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.copy' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.copy' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.copy' (string expected, got nil)")
probe("file.currentdir", file.currentdir, "(string)")
probe("file.exists", file.exists, "!bad argument #1(file_name) to 'file.exists' (string expected, got no value)", "!bad argument #1(file_name) to 'file.exists' (string expected, got nil)", "(false,string)")
probe("file.find", file.find, "!bad argument #1pattern to 'file.find' (string.table expected, got no value)", "!bad argument #1pattern to 'file.find' (string.table expected, got nil)", "(table)")
probe("file.get_line", file.get_line, "!bad argument #1(file_name) to 'file.get_line' (string expected, got no value)", "!bad argument #2(line_number) to 'file.get_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.get_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.get_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.get_line' (integer expected, got nil)")
probe("file.get_lines", file.get_lines, "!bad argument #1(file_name) to 'file.get_lines' (string expected, got no value)", "!bad argument #1(file_name) to 'file.get_lines' (string expected, got nil)", "(nil,string)")
probe("file.insert_line", file.insert_line, "!bad argument #1(file_name) to 'file.insert_line' (string expected, got no value)", "!bad argument #1(file_name) to 'file.insert_line' (string expected, got nil)", "!bad argument #2(line_number) to 'file.insert_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.insert_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.insert_line' (integer expected, got nil)")
probe("file.insert_lines", file.insert_lines, "!bad argument #1(file_name) to 'file.insert_lines' (string expected, got no value)", "!bad argument #1(file_name) to 'file.insert_lines' (string expected, got nil)", "!bad argument #2(line_number) to 'file.insert_lines' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.insert_lines' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.insert_lines' (integer expected, got nil)")
probe("file.lattrs", file.lattrs, "!bad argument #1(path) to 'file.lattrs' (string expected, got no value)", "!bad argument #1(path) to 'file.lattrs' (string expected, got nil)", "(nil,string,number)")
probe("file.line_count", file.line_count, "!bad argument #1(file_name) to 'file.line_count' (string expected, got no value)", "!bad argument #1(file_name) to 'file.line_count' (string expected, got nil)", "(nil,string)")
probe("file.link", file.link, "!bad argument #1(src_path) to 'file.link' (string expected, got no value)", "!bad argument #1(src_path) to 'file.link' (string expected, got nil)", "!bad argument #2(dst_path) to 'file.link' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.link' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.link' (string expected, got nil)")
probe("file.list", file.list, "!bad argument #1(dir_name) to 'file.list' (string.table expected, got no value)", "!bad argument #1(dir_name) to 'file.list' (string.table expected, got nil)", "(nil,string)")
probe("file.md5", file.md5, "!bad argument #1(file_name) to 'file.md5' (string expected, got no value)", "!bad argument #1(file_name) to 'file.md5' (string expected, got nil)", "(nil,string)")
probe("file.mkdir_p", file.mkdir_p, "!bad argument #1(path) to 'file.mkdir_p' (string expected, got no value)", "!bad argument #1(path) to 'file.mkdir_p' (string expected, got nil)", "(false,string)", "(true)")
probe("file.move", file.move, "!bad argument #1(src_path) to 'file.move' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.move' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.move' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.move' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.move' (string expected, got nil)")
probe("file.path.add_component", file.path.add_component, "!bad argument #1 to 'path_by_appending_path_component' (string expected, got no value)", "!bad argument #1 to 'path_by_appending_path_component' (string expected, got nil)", "!bad argument #2 to 'path_by_appending_path_component' (string expected, got no value)", "!bad argument #2 to 'path_by_appending_path_component' (string expected, got no value)", "!bad argument #2 to 'path_by_appending_path_component' (string expected, got nil)")
probe("file.path.add_extension", file.path.add_extension, "!bad argument #1 to 'path_add_extension' (string expected, got no value)", "!bad argument #1 to 'path_add_extension' (string expected, got nil)", "!bad argument #2 to 'path_add_extension' (string expected, got no value)", "!bad argument #2 to 'path_add_extension' (string expected, got no value)", "!bad argument #2 to 'path_add_extension' (string expected, got nil)")
probe("file.path.components", file.path.components, "!bad argument #1 to 'path_components' (string expected, got no value)", "!bad argument #1 to 'path_components' (string expected, got nil)", "(table)")
probe("file.path.extension", file.path.extension, "!bad argument #1 to 'path_extension' (string expected, got no value)", "!bad argument #1 to 'path_extension' (string expected, got nil)", "(string)")
probe("file.path.last_component", file.path.last_component, "!bad argument #1 to 'path_last_component' (string expected, got no value)", "!bad argument #1 to 'path_last_component' (string expected, got nil)", "(string)")
probe("file.path.normalize", file.path.normalize, "!bad argument #1 to 'path_normalize' (string expected, got no value)", "!bad argument #1 to 'path_normalize' (string expected, got nil)", "(string)")
probe("file.path.remove_extension", file.path.remove_extension, "!bad argument #1 to 'path_remove_extension' (string expected, got no value)", "!bad argument #1 to 'path_remove_extension' (string expected, got nil)", "(string)")
probe("file.path.remove_last_component", file.path.remove_last_component, "!bad argument #1 to 'path_by_deleting_last_path_component' (string expected, got no value)", "!bad argument #1 to 'path_by_deleting_last_path_component' (string expected, got nil)", "(string)")
probe("file.path.resolve_symlinks", file.path.resolve_symlinks, "!bad argument #1 to 'path_resolve_symlinks' (string expected, got no value)", "!bad argument #1 to 'path_resolve_symlinks' (string expected, got nil)", "(string)")
probe("file.reads", file.reads, "!bad argument #1(file_name) to 'file.reads' (string expected, got no value)", "!bad argument #1(file_name) to 'file.reads' (string expected, got nil)", "(nil,string)")
probe("file.remove", file.remove, "!bad argument #1(path) to 'file.remove' (string expected, got no value)", "!bad argument #1(path) to 'file.remove' (string expected, got nil)", "(false,string)", "(true)", "(false,string)")
probe("file.remove_line", file.remove_line, "!bad argument #1(file_name) to 'file.remove_line' (string expected, got no value)", "!bad argument #2(line_number) to 'file.remove_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.remove_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.remove_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.remove_line' (integer expected, got nil)")
probe("file.set_line", file.set_line, "!bad argument #1(file_name) to 'file.set_line' (string expected, got no value)", "!bad argument #2(line_number) to 'file.set_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.set_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.set_line' (integer expected, got no value)", "!bad argument #2(line_number) to 'file.set_line' (integer expected, got nil)")
probe("file.set_lines", file.set_lines, "!bad argument #1(file_name) to 'file.set_lines' (string expected, got no value)", "!bad argument #1(file_name) to 'file.set_lines' (string expected, got nil)", "!bad argument #2(lines) to 'file.set_lines' (table expected, got no value)", "!bad argument #2(lines) to 'file.set_lines' (table expected, got no value)", "!file.set_lines: đối số 2 phải là bảng các dòng")
probe("file.sha1", file.sha1, "!bad argument #1(file_name) to 'file.sha1' (string expected, got no value)", "!bad argument #1(file_name) to 'file.sha1' (string expected, got nil)", "(nil,string)")
probe("file.size", file.size, "!bad argument #1(file_name) to 'file.size' (string expected, got no value)", "!bad argument #1(file_name) to 'file.size' (string expected, got nil)", "(nil,string)")
probe("file.touch", file.touch, "!bad argument #1(path) to 'file.touch' (string expected, got no value)", "!bad argument #1(path) to 'file.touch' (string expected, got nil)", "(nil,string,number)")
probe("file.unzip", file.unzip, "!bad argument #1(zip_path) to 'file.unzip' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.unzip' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.unzip' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.unzip' (string expected, got no value)", "!bad argument #2(dst_path) to 'file.unzip' (string expected, got nil)")
probe("file.writes", file.writes, "!bad argument #1(file_name) to 'file.writes' (string expected, got no value)", "!bad argument #2(data) to 'file.writes' (string expected, got no value)", "!bad argument #2(data) to 'file.writes' (string expected, got no value)", "!bad argument #2(data) to 'file.writes' (string expected, got no value)", "!bad argument #2(data) to 'file.writes' (string expected, got nil)")
probe("file.zip", file.zip, "!bad argument #1(zip_path) to 'file.zip' (string expected, got no value)", "!bad argument #2(files_path) to 'file.zip' (string.table expected, got no value)", "!bad argument #2(files_path) to 'file.zip' (string.table expected, got no value)", "!bad argument #2(files_path) to 'file.zip' (string.table expected, got no value)", "!bad argument #2(files_path) to 'file.zip' (string.table expected, got nil)")

local p = '雪.txt'
assert(file.set_lines(p, {'one','雪'}))
assert(file.reads(p) == 'one\r\n雪')
assert(not pcall(file.insert_lines,p,1,'bad'))
assert(file.reads(p) == 'one\r\n雪')
assert(file.get_line(p,-1) == '雪' and file.line_count(p) == 2)
assert(file.path.extension(p) == 'txt')
assert(file.copy(p,'copy') and file.move('copy','moved'))
assert(file.md5('moved') == string.md5(file.reads(p)))
assert(file.sha1('moved') == string.sha1(file.reads(p)))
assert(file.zip('a.zip',p) and file.unzip('a.zip','out'))
assert(file.reads('out/'..p) == file.reads(p))
assert(getmetatable(file.path.components('雪/x')) == json.array_mt)
for _, fn in ipairs{file.zip,file.unzip,file.copy,file.move} do
    local ok, message = pcall(fn,1,'target')
    assert(not ok and message:find('string expected, got number',1,true), message)
end
assert(file.mkdir_p('src') and file.mkdir_p('dst'))
assert(file.writes('src/x','new') and file.writes('dst/x','old'))
assert(file.writes('src/y','雪') and file.move('src','dst','merge'))
assert(file.reads('src/x')=='new' and file.reads('dst/x')=='old' and file.reads('dst/y')=='雪')
assert(file.chdir(base))
assert(file.remove(dir))
