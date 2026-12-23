# netplan_vrf

Create a Virtual Routing and Forwarding device with its own routing table.
The default action writes a fragment. Use `:delete` to remove the fragment
without supplying its table or members.

| Property | Type | Default | Purpose |
| --- | --- | --- | --- |
| `table` | Integer | Required for creation | Routing table ID from 1 to 4294967295. Choose an unused table. |
| `interfaces` | Array | `[]` | Member device IDs. An empty array creates a VRF without members. |

Declare members before the VRF. Netplan uses the VRF table for the device's
routes and routing policy. The [interface properties](netplan_ethernet.md)
for routes, policy and renderer and the [file settings](netplan_config.md)
are shared.

## Example

```ruby
netplan_ethernet 'lan' do
  filename '10-lan.yaml'
  match macaddress: '02:00:00:00:00:99'
  wakeonlan true
  addresses ['192.0.2.10/24']
end

netplan_vrf 'blue' do
  filename '20-blue.yaml'
  table 100
  interfaces ['lan']
  routes [{ to: 'default', via: '192.0.2.1' }]
end
```
