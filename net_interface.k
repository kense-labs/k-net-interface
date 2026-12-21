namespace net_interface;
import std;
import os;
import .internal.interface_ip;
struct Entry { name: u8[..15], cidr: u8[..64], up: bool }
struct Address { ip: u8[..45], prefix: i64, ipv6: bool, unicast: bool }
inline fn interface_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "invalid interface or CIDR"; } if rc == 2 { return "interface down"; }
    if rc == 3 { return "interface absent"; } if rc == 4 { return "multiple IPv4 addresses"; } if rc == 5 { return "no unicast address"; }
    if rc == 6 { return "snapshot too large"; } return "cannot read Linux IPv6 addresses";
}
inline fn valid_name(name: const u8[:]) -> bool {
    if name.len == 0 || name.len > 15 || name == "." || name == ".." { return false; }
    for c in name { if c <= 32 || c == 127 || c == 47 || c == 58 { return false; } } return true;
}
fn canonical(b: const u8[:]) -> u8[>..] {
    let digits = "0123456789abcdef"; var out = str(""); var start = -1; var best = 1; var run = 0;
    for i in 8 {
        if b[2 * i] == 0 && b[2 * i + 1] == 0 { run += 1; if run > best { best = run; start = i + 1 - run; } } else { run = 0; }
    }
    for i in 8 {
        if i == start { out.append("::"); continue; }
        if start >= 0 && i > start && i < start + best { continue; }
        if i > 0 && (start < 0 || i != start + best) { out.push(58); }
        var seen = false;
        for j in 4 { let x = b[2 * i + j / 2]; let d = if j % 2 == 0 { x >> 4 } else { x & 15 };
            if d != 0 || seen || j == 3 { out.push(digits[d]); seen = true; }
        }
    }
    return out;
}
fn list_addresses(entries: const Entry[:], name: const u8[:], out: Address[>..]&) -> i64 {
    if !valid_name(name) { return 1; } if entries.len > 4096 { return 6; }
    var next: Address[>..] = [];
    for e in entries {
        if e.name[..] != name { continue; } if !e.up { return 2; }
        let host, mask, found = split_once(e.cidr, 47);
        if !found || mask.len == 0 || mask.len > 3 { return 1; }
        var prefix = 0; for c in mask { if c < 48 || c > 57 { return 1; } prefix = prefix * 10 + c - 48; }
        var b: u8[16] = [0; 16]; let size = interface_ip::parse(host, b);
        if size == 0 || prefix > 8 * size { return 1; }
        var mapped = size == 16 && b[10] == 255 && b[11] == 255;
        for i in 10 { if b[i] != 0 { mapped = false; } }
        if mapped {
            if prefix < 96 { return 1; } prefix -= 96; for i in 4 { b[i] = b[12 + i]; }
        }
        if size == 4 || mapped {
            let text = str(b[0] as i64, ".", b[1] as i64, ".", b[2] as i64, ".", b[3] as i64);
            let ok = text[..] != "0.0.0.0" && text[..] != "255.255.255.255" && b[0] != 127 && !(b[0] == 169 && b[1] == 254) && (b[0] & 240) != 224;
            next.push(Address { text, prefix, false, ok });
        } else {
            let text = canonical(b);
            let ok = text[..] != "::" && text[..] != "::1" && b[0] != 255 && !(b[0] == 254 && (b[1] & 192) == 128);
            next.push(Address { text, prefix, true, ok });
        }
    }
    if next.len == 0 { return 3; } for a in next { out.push(a); } return 0;
}
inline fn node_ip(entries: const Entry[:], name: const u8[:], out: u8[>..]&) -> i64 {
    var addresses: Address[>..] = []; let rc = list_addresses(entries, name, addresses); if rc != 0 { return rc; }
    var v4 = str(""); var v6 = str("");
    for a in addresses {
        if !a.unicast { continue; }
        if a.ipv6 { if v6.len == 0 { v6.append(a.ip); } }
        else { if v4.len != 0 { return 4; } v4.append(a.ip); }
    }
    if v4.len == 0 && v6.len == 0 { return 5; }
    out.append(v4); if v4.len > 0 && v6.len > 0 { out.push(44); } out.append(v6); return 0;
}
inline fn hex_number(s: const u8[:]) -> i64 {
    if s.len == 0 || s.len > 8 { return -1; } var n = 0;
    for c in s { let d = ascii::hex_value(c); if d < 0 { return -1; } n = n * 16 + d; } return n;
}
// The IPv6 proc file has no IFF_UP flag. Link state comes from the caller.
fn parse_inet6(data: const u8[:], name: const u8[:], up: bool, out: Address[>..]&) -> i64 {
    if data.len > 524288 { return 6; }
    var entries: Entry[>..] = [];
    for line in split(data, 10) {
        if line.len == 0 { continue; } if line.len > 128 { return 1; }
        var fields: u8[..32][>..] = [];
        for s in split(line, 32) { if s.len == 0 { continue; } if s.len > 32 { return 1; } fields.push(s); }
        if fields.len != 6 || fields[0].len != 32 || !valid_name(fields[5]) { return 1; }
        for j in 4 { if hex_number(fields[j + 1]) < 0 { return 1; } }
        let prefix = hex_number(fields[2]); if prefix > 128 || hex_number(fields[1]) == 0 { return 1; }
        var cidr = str(""); for j in 8 { let word = fields[0][4 * j..4 * j + 4]; if hex_number(word) < 0 { return 1; } if j > 0 { cidr.push(58); } cidr.append(word); }
        cidr.append(str("/", prefix)); if entries.len >= 4096 { return 6; }
        entries.push(Entry { fields[5], cidr, up });
    }
    return list_addresses(entries, name, out);
}
inline fn read_inet6_file(path: const u8[:], name: const u8[:], up: bool, out: Address[>..]&) -> i64 {
    let id = os_reader::open(path); if id == 0 { return 7; } defer os_reader::close(id);
    var raw = str(""); loop { let n = os_reader::read(id, raw, 4096); if n < 0 { return 7; } if n == 0 { break; } if raw.len > 524288 { return 6; } }
    return parse_inet6(raw, name, up, out);
}
inline fn linux_ipv6(name: const u8[:], up: bool, out: Address[>..]&) -> i64 {
    return read_inet6_file("/proc/net/if_inet6", name, up, out);
}

// ---- kube-router/v2 Kubernetes NetworkPolicy evaluation ----

struct NetPolRule {
    cidr:        u8[..64] = "",
    except_cidr: u8[..64] = "",
    proto:       u8[..8]  = "TCP",
    port_start:  i64      = 0,
    port_end:    i64      = 0,
}

inline fn netpol_ip_in_cidr(ip: const u8[:], cidr: const u8[:]) -> bool {
    var ib: u8[16] = [0; 16];
    if interface_ip::parse(ip, ib) != 4 { return false; }
    let net_s, mask_s, ok = split_once(cidr, 47);
    if !ok || mask_s.len == 0 || mask_s.len > 2 { return false; }
    var bits: i64 = 0;
    for c in mask_s {
        if c < '0' || c > '9' { return false; }
        bits = bits * 10 + (c - '0');
    }
    if bits < 0 || bits > 32 { return false; }
    var nb: u8[16] = [0; 16];
    if interface_ip::parse(net_s, nb) != 4 { return false; }
    for i in bits {
        let m = (128 >> (i % 8)) as u8;
        if (ib[i / 8] & m) != (nb[i / 8] & m) { return false; }
    }
    return true;
}

inline fn netpol_eval(selected: bool, rules: const NetPolRule[:], src_ip: const u8[:], proto: const u8[:], dst_port: i64) -> bool {
    if !selected { return true; }
    if dst_port < 1 || dst_port > 65535 { return false; }
    if proto != "TCP" && proto != "UDP" && proto != "SCTP" { return false; }
    var ib: u8[16] = [0; 16];
    if interface_ip::parse(src_ip, ib) != 4 { return false; }
    for r in rules {
        if r.proto.len > 0 && r.proto[..] != proto { continue; }
        if r.port_start > 0 {
            let hi = if r.port_end > 0 { r.port_end } else { r.port_start };
            if hi < r.port_start || dst_port < r.port_start || dst_port > hi { continue; }
        }
        if r.cidr.len > 0 && !netpol_ip_in_cidr(src_ip, r.cidr[..]) { continue; }
        if r.except_cidr.len > 0 && netpol_ip_in_cidr(src_ip, r.except_cidr[..]) { continue; }
        return true;
    }
    return false;
}
