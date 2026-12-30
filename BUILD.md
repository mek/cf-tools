# The CF Build Process

We had a tab seperated file for the inventory, somethign along the 
lines of

Name    IP  Netmask     GW  location    group(s)    env     notes

* IP/Netmask/GW were with all filled of left empty for DHCP
* Location was a datacenter:rack:slot, or cloud:account:region
* Groups were groups assign to the systems (api_server, web, db, etc).
  * Groups were a collection of sevices
    * mysql_db
    * stage_config
    * rhel_os
    * etc.
* Environment was prod/qa/stage/dev



