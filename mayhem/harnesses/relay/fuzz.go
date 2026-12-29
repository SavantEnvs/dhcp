// Package relay fuzzes DHCPv6 relay handling: decapsulation, MAC extraction, re-encapsulation.
package relay

import "github.com/insomniacslk/dhcp/dhcpv6"

func Fuzz(data []byte) int {
	pkt, err := dhcpv6.FromBytes(data)
	if err != nil {
		return -1
	}
	dhcpv6.ExtractMAC(pkt)
	dhcpv6.GetTransactionID(pkt)
	if inner, err := dhcpv6.DecapsulateRelay(pkt); err == nil {
		inner.ToBytes()
	}
	dhcpv6.DecapsulateRelayIndex(pkt, -1)
	dhcpv6.DecapsulateRelayIndex(pkt, 0)
	if r, ok := pkt.(*dhcpv6.RelayMessage); ok {
		if m, err := r.GetInnerMessage(); err == nil {
			m.Summary()
		}
		dhcpv6.EncapsulateRelay(pkt, dhcpv6.MessageTypeRelayForward, r.LinkAddr, r.PeerAddr)
	}
	return 0
}
