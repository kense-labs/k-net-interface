import std;
import net_interface from "..";
import net;
import os;
fn echo(host: const u8[:]) {
    let l = net::listen_tcp(host, 0); assert(l > 0); defer net::close(l);
    assert(net::accept(l, 5) == 0);
    let c = net::connect_tcp(host, net::local_port(l), 1000); assert(c > 0); defer net::close(c);
    let peer = net::accept(l, 1000); assert(peer > 0); defer net::close(peer);
    assert(net::set_timeout(c, 500, 500) && net::set_timeout(peer, 500, 500));
    assert(net::write_all(c, "OK") && net::shutdown_write(c));
    var data = str(""); assert(net::read(peer, data, 1) == 1 && net::read(peer, data, 1) == 1 && net::read(peer, data, 1) == 0);
    assert(net::write_all(peer, data) && net::shutdown_write(peer));
    assert(net::read(c, data, 1) == 1 && net::read(c, data, 1) == 1 && net::read(c, data, 1) == 0 && data[..] == "OKOK");
}
fn main() {
    let line = "00000000000000000000000000000001 01 80 10 80       lo\n";
    let other = "20010db8000000000000000000000001 12 40 00 80     eth0\n";
    var a: net_interface::Address[>..] = [];
    assert(net_interface::parse_inet6(str(line, other), "lo", true, a) == 0 && a.len == 1 && a[0].ip[..] == "::1" && !a[0].unicast && a[0].prefix == 128);
    assert(net_interface::parse_inet6(str(other, "bad\n"), "eth0", true, a) == 1 && a.len == 1);
    assert(net_interface::parse_inet6(other, "eth0", false, a) == 2 && a.len == 1);
    assert(net_interface::parse_inet6(other, "eth0", true, a) == 0 && a[1].ip[..] == "2001:db8::1" && a[1].prefix == 64);
    let entries = [net_interface::Entry { "lo", "127.0.0.1/8", true }, net_interface::Entry { "eth0", "::ffff:c000:201/120", true }, net_interface::Entry { "eth0", "2001:0:0:1:0:0:1:1/64", true }];
    var ip = str(""); assert(net_interface::node_ip(entries, "eth0", ip) == 0 && ip[..] == "192.0.2.1,2001::1:0:0:1:1");
    assert(net_interface::list_addresses(entries, "lo", a) == 0 && a.len == 3 && !a[2].unicast);
    assert(net_interface::interface_diagnostic(2) == "interface down");
    echo(a[0].ip); echo(a[2].ip);
    var live: net_interface::Address[>..] = [];
    let rc = net_interface::linux_ipv6("lo", true, live); assert(rc == 7 || rc == 3 || (rc == 0 && live.len > 0));
    let np = [net_interface::NetPolRule { cidr: "10.42.0.0/16", except_cidr: "10.42.1.0/24", proto: "TCP", port_start: 80, port_end: 8080 }];
    assert(net_interface::netpol_eval(false, [], "192.168.1.1", "TCP", 443));
    assert(!net_interface::netpol_eval(true, [], "10.42.2.5", "TCP", 80));
    assert(net_interface::netpol_eval(true, np, "10.42.2.5", "TCP", 443));
    assert(!net_interface::netpol_eval(true, np, "10.42.1.5", "TCP", 443));
    assert(!net_interface::netpol_eval(true, np, "10.42.2.5", "UDP", 443));
    assert(!net_interface::netpol_eval(true, np, "10.42.2.5", "TCP", 22));
    for drc in 8 { assert(net_interface::interface_diagnostic(drc).len > 0); }
    let f6 = str("inet6-", random_seed()); assert(write_file(f6, str(line, other))); defer delete_file(f6);
    var from_file: net_interface::Address[>..] = [];
    assert(net_interface::read_inet6_file(f6, "lo", true, from_file) == 0 && from_file.len == 1);
    print("E2E OK");
}
