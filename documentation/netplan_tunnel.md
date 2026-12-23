# netplan_tunnel

Use `:create` (default) to write a GRE or VXLAN fragment and `:delete` to
remove it. The resource name identifies the tunnel.

## Properties

| Property | Type | Purpose |
| --- | --- | --- |
| `tunnel_mode` | String | Required for creation. Choose `gre` or `vxlan`. The shared `mode` property controls file permissions. |
| `local`, `remote` | String | Tunnel endpoints. Both are required for GRE. |
| `id` | Integer | Required VXLAN network identifier from 1 to 16777215. |
| `link` | String | Optional VXLAN parent device. Declare the parent first. |
| `port` | Integer | Optional VXLAN destination port from 1 to 65535. |

The [common interface properties](netplan_ethernet.md) and [file and execution
properties](netplan_config.md) also apply.

## Examples

```ruby
netplan_tunnel 'gre1' do
  tunnel_mode 'gre'
  local '192.0.2.1'
  remote '192.0.2.2'
  addresses ['198.51.100.1/30']
end

netplan_tunnel 'vx0' do
  tunnel_mode 'vxlan'
  id 42
  link 'eth0'
  remote '192.0.2.3'
  port 4789
end
```
