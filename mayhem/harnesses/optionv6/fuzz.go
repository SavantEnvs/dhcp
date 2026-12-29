// Package optionv6 fuzzes the DHCPv6 per-option parsers: the first two bytes pick the
// option code, the rest is that option's payload. Also runs Options.FromBytes on the whole input.
package optionv6

import (
	"encoding/binary"

	"github.com/insomniacslk/dhcp/dhcpv6"
)

func Fuzz(data []byte) int {
	// Precondition from ParseOption's contract: an option code is 2 bytes (RFC 8415 §21.1).
	if len(data) < 2 {
		return -1
	}
	code := dhcpv6.OptionCode(binary.BigEndian.Uint16(data[:2]))
	opt, err := dhcpv6.ParseOption(code, data[2:])
	if err == nil {
		opt.ToBytes()
		opt.String()
	}
	var opts dhcpv6.Options
	if err := opts.FromBytes(data); err == nil {
		opts.ToBytes()
	}
	if err != nil {
		return -1
	}
	return 0
}
