# netplan Cookbook Changelog

This file is used to list changes made in each version of the netplan cookbook.

## [1.2.0](https://github.com/sous-chefs/netplan/compare/v1.1.1...v1.2.0) (2026-12-23)


### Features

* manage VRFs and Ethernet Wake-on-LAN ([#54](https://github.com/sous-chefs/netplan/issues/54)) ([63b3d42](https://github.com/sous-chefs/netplan/commit/63b3d42dc321d70ccf914a198ce53383cf9dafad))
* manage wireless interfaces and tunnels and retry Netplan generation ([#53](https://github.com/sous-chefs/netplan/issues/53)) ([3a68550](https://github.com/sous-chefs/netplan/commit/3a685502c7e39cf0c6526af8e2213e79db4c1ab4))
* support DHCP overrides and policy routing with VLAN validation ([#50](https://github.com/sous-chefs/netplan/issues/50)) ([9a8108a](https://github.com/sous-chefs/netplan/commit/9a8108ab34ea7ead030628a2cfaafb5b9e089ae9))
* validate staged Netplan changes and retry or defer apply ([#51](https://github.com/sous-chefs/netplan/issues/51)) ([5549627](https://github.com/sous-chefs/netplan/commit/5549627233de17466555f3d568056e89f1a96695))

## [1.1.1](https://github.com/sous-chefs/netplan/compare/v1.1.0...v1.1.1) (2026-12-21)


### Bug Fixes

* **ci:** grant PR title validation access ([461e95f](https://github.com/sous-chefs/netplan/commit/461e95f52f579c71be2d1aae64510e95f9927ea3))

## [1.1.0](https://github.com/sous-chefs/netplan/compare/v1.0.0...v1.1.0) (2026-06-30)


### Features

* add netplan cookbook ([#40](https://github.com/sous-chefs/netplan/issues/40)) ([8ac663e](https://github.com/sous-chefs/netplan/commit/8ac663eca48858afce05dfbdff2037efab257478))


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#32](https://github.com/sous-chefs/netplan/issues/32)) ([f010117](https://github.com/sous-chefs/netplan/commit/f010117bbfb88fb6dba70abeeef379d0add8d985))

## [0.1.13](https://github.com/sous-chefs/netplan/compare/0.1.12...v0.1.13) (2025-10-15)


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#32](https://github.com/sous-chefs/netplan/issues/32)) ([f010117](https://github.com/sous-chefs/netplan/commit/f010117bbfb88fb6dba70abeeef379d0add8d985))

## 0.1.2 - *2023-03-13*

* Update workflows to 2.0.1
* Remove mdl and replace with markdownlint-cli2
* Update tested platforms
