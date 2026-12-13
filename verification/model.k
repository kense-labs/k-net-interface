import std;
import net_interface from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    let first = ["10.1.2.3/24", "127.0.0.1/8", "169.254.1.1/16", "224.0.0.1/32", "0.0.0.0/0", "255.255.255.255/32", "192.0.2.1/33", "300.1.1.1/8"];
    let second = ["2001:DB8:0:0:0:0:0:1/64", "fd00::/8", "::1/128", "::/0", "fe80::3/64", "ff02::1/16", "::1/129", "1:::3/64"];
    var k = 0;
    for i in first.len { for j in second.len { for mode in 5 {
        let items = [net_interface::Entry { "en0", first[i], true }, net_interface::Entry { "en0", second[j], mode != 1 }, net_interface::Entry { if mode == 2 { "en0" } else { "en1" }, "10.1.2.4/24", true }, net_interface::Entry { if mode == 3 { "en0" } else { "en1" }, "fd01::1/64", true }];
        var out = str("!"); let rc = net_interface::node_ip(items, if mode == 4 { "eth0" } else { "en0" }, out);
        let code = if mode == 4 { 3 } else if i >= 6 { 1 } else if mode == 1 { 2 } else if j >= 6 { 1 } else if i == 0 && mode == 2 { 4 } else if i > 0 && j >= 2 && mode == 0 { 5 } else { 0 };
        var expect = str("!");
        if code == 0 {
            if i == 0 { expect.append("10.1.2.3"); } else if mode == 2 { expect.append("10.1.2.4"); }
            if j < 2 || mode == 3 { if expect.len > 1 { expect.push(44); } expect.append(if j == 0 { "2001:db8::1" } else if j == 1 { "fd00::" } else { "fd01::1" }); }
        }
        law(k, code == 0, rc == 0, rc == code && out[..] == expect[..] && items[0].cidr[..] == first[i]); k += 1;
    } } }
    let masks = ["00", "08", "40", "80", "81", "gg"]; let widths = [0, 8, 64, 128, 0, 0];
    for i in masks.len { for j in 4 { for enabled in 2 {
        let raw = str("00000000000000000000000000000001 01 ", masks[i], " 10 80 lo\n", if j == 1 { "malformed" } else { "" });
        var rows: net_interface::Address[>..] = [net_interface::Address { "before", 1, false, false }];
        let rc = net_interface::parse_inet6(raw, if j == 2 { "eth0" } else { "lo" }, enabled == 1, rows);
        let code = if i >= 4 || j == 1 { 1 } else if j == 2 { 3 } else if enabled == 0 { 2 } else { 0 };
        let again = if j == 3 { net_interface::parse_inet6(raw, "lo", true, rows) } else { -1 };
        let count = 1 + (if code == 0 { 1 } else { 0 }) + (if j == 3 && i < 4 { 1 } else { 0 });
        law(k, code == 0, rc == 0, code == rc && rows.len == count && rows[0].ip[..] == "before" && (count == 1 || (rows[1].prefix == widths[i] && rows[1].ip[..] == "::1")) && (j != 3 || again == (if i < 4 { 0 } else { 1 }))); k += 1;
    } } }
    // 368..431 (64): kube-router NetworkPolicy CIDR/except/proto/port evaluation
    let rules = [net_interface::NetPolRule { cidr: "10.42.0.0/16", except_cidr: "10.42.1.0/24", proto: "TCP", port_start: 80, port_end: 443 }];
    let ips = ["10.42.2.9", "10.42.1.9", "10.43.0.1", "bad-ip"];
    let protos = ["TCP", "UDP"];
    let ports = [80, 443, 8080, 0];
    for sel in 2 {
        for ii in 4 {
            for pi in 2 {
                for pti in 4 {
                    let ok = net_interface::netpol_eval(sel == 1, rules, ips[ii], protos[pi], ports[pti]);
                    let want = if sel == 0 { true } else { ii == 0 && pi == 0 && (pti == 0 || pti == 1) };
                    law(k, want, ok, true); k += 1;
                }
            }
        }
    }
}
