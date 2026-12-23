# netplan_wifi

Use `:create` (default) to write a Wi-Fi fragment and `:delete` to remove it.
The resource name identifies the wireless interface.

## Properties

`access_points` is required on create. Supply a non-empty hash mapping SSIDs
to Netplan settings. Use an empty settings hash for an open access point.
The resource marks the generated file sensitive and defaults to mode `0600`.
Load passwords from a protected source. The generated file contains these
settings in plain text.

The [common interface properties](netplan_ethernet.md) and [file and execution
properties](netplan_config.md) also apply. Use `interface_renderer` for a
device-specific override on mixed networks.

## Example

```ruby
netplan_wifi 'wlan0' do
  interface_renderer 'NetworkManager'
  dhcp4 true
  access_points 'Office' => { password: office_password }, 'Guest' => {}
end
```
