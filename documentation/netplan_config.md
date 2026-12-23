# netplan_config

Writes a Netplan YAML fragment under `/etc/netplan`.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Writes the YAML fragment and runs `netplan generate` when the file changes. Default. |
| `:delete` | Deletes the YAML fragment and runs `netplan generate` when the file changes. |

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `config` | Hash | required for `:create` | Netplan YAML content as a Ruby hash. Symbol keys are normalized to strings. |
| `filename` | String, nil | resource name plus `.yaml` | Filename under `config_dir`. A `.yml` suffix is normalised to `.yaml` for both create and delete. |
| `config_dir` | String | `/etc/netplan` | Directory for managed YAML fragments. |
| `owner` | String | `root` | File owner. |
| `group` | String | `root` | File group. |
| `mode` | String | `0600` | File mode. |
| `install_package` | true, false | `true` | Install `netplan.io` before writing the fragment. |
| `validate_config` | true, false | `true` | Run `netplan generate` when the fragment changes. |
| `apply` | true, false, :deferred | `false` | Apply immediately, skip live changes or batch changes at the end of the run. |
| `apply_command` | String | `netplan apply` | Command used for immediate and deferred apply. |

## Validation

Before writing or removing a changed fragment, Chef checks the proposed
configuration with `netplan generate --root-dir` in a private temporary directory.
The check combines vendor, persistent and runtime YAML files. A custom
`config_dir` overlays the persistent layer during validation. A failed check
leaves the original fragment intact. Successful changes still regenerate the
host configuration. Netplan only loads live fragments from its standard paths.

Netplan recognises `.yaml` fragments. The cookbook uses that extension during
staging and on disk. If the requested `.yml` file still exists, creation and
deletion stop before touching either file. Review both names, back up and move
the legacy `.yml` file outside the Netplan directory, then converge. If the
`.yaml` file belongs to another resource, choose a distinct filename first.

If host generation fails after a successful check, the next converge retries it
from a marker in the Chef file cache even if the fragment is unchanged or already
deleted. Apply waits for successful generation when validation is enabled.

## Applying changes

Use `apply :deferred` on related resources to run one apply per distinct
`apply_command` at the end of the Chef run. Declare dependencies before their
consumers because validation still checks each fragment individually.

An immediate apply records pending work per fragment and command in the Chef
file cache. Deferred resources share one marker per command. After an apply
failure, the next converge with the same settings retries even when the YAML
is unchanged. A successful command removes the marker. Keep `apply false`
when live network changes are undesirable.

## Examples

```ruby
netplan_config '10-static' do
  config(
    network: {
      version: 2,
      renderer: 'networkd',
      ethernets: {
        eth0: {
          dhcp4: false,
          addresses: ['192.0.2.10/24'],
        },
      },
    }
  )
end
```

```ruby
netplan_config '50-lan' do
  apply true
  config('network' => { 'version' => 2 })
end
```
