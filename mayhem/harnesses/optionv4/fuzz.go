// Package optionv4 fuzzes the DHCPv4 options parsers: Options.FromBytes and the typed
// per-option FromBytes; the first byte selects the typed parser, the rest is its payload.
package optionv4

import "github.com/insomniacslk/dhcp/dhcpv4"

type parser interface {
	FromBytes([]byte) error
	String() string
}

func Fuzz(data []byte) int {
	// Precondition: a selector byte is needed to choose the parser.
	if len(data) < 1 {
		return -1
	}
	sel, rest := data[0], data[1:]
	opts := dhcpv4.Options{}
	if err := opts.FromBytes(data); err == nil {
		opts.ToBytes()
		opts.String()
	}
	var p parser
	var toBytes func() []byte
	switch sel % 11 {
	case 0:
		v := &dhcpv4.RelayOptions{}
		p, toBytes = v, func() []byte { return v.ToBytes() }
	case 1:
		v := &dhcpv4.Routes{}
		p, toBytes = v, v.ToBytes
	case 2:
		v := &dhcpv4.VIVCIdentifiers{}
		p, toBytes = v, v.ToBytes
	case 3:
		v := &dhcpv4.IPs{}
		p, toBytes = v, v.ToBytes
	case 4:
		v := &dhcpv4.OptionCodeList{}
		p, toBytes = v, v.ToBytes
	case 5:
		v := &dhcpv4.Strings{}
		p, toBytes = v, v.ToBytes
	case 6:
		v := dhcpv4.String("")
		p, toBytes = &v, v.ToBytes
	case 7:
		v := &dhcpv4.IPMask{}
		p, toBytes = v, v.ToBytes
	case 8:
		v := new(dhcpv4.AutoConfiguration)
		p, toBytes = v, v.ToBytes
	case 9:
		v := new(dhcpv4.Duration)
		p, toBytes = v, v.ToBytes
	default:
		v := new(dhcpv4.MessageType)
		p, toBytes = v, v.ToBytes
	}
	if err := p.FromBytes(rest); err != nil {
		return -1
	}
	toBytes()
	p.String()
	return 0
}
