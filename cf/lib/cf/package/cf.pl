#BRIEF: Dispatch package operations to the OS package module
use strict;

my $required = $this_vars->{required} // "";
my $updates = $this_vars->{updates} // "all";


my $osname = getos("name");
my $svc_realpkg;
if ($osname =~ /^(rhel|redhat|fedora)$/) {
    $svc_realpkg = get_module("yumpkg");
} elsif ($osname =~ /^(debian|ubuntu)$/) {
    $svc_realpkg = get_module("aptpkg");
} elsif ($osname eq "darwin") {
    $svc_realpkg = get_module("brew");
} else {
    die "no package system for $osname";
}


#----
# Public operations

sub install {
    my ($o, @packages) = get_options({}, @_);
    $svc_realpkg->install(@packages);
}
null_op('install', 'install packages');

sub remove {
    my ($o, @packages) = get_options({}, @_);
    $svc_realpkg->remove(@packages);
}
null_op('remove', 'remove packages');

# Only this module has maintenance, not the real ones. Otherwise a host that uses
# both would be updated twice.
sub maint {
    my ($o) = get_options({}, @_);
    die "package: bad value for updates: '$updates' (should be all, security or none)\n"
        unless $updates =~ /^(all|security|none)\z/;
    $svc_realpkg->upgrade($updates) if $updates ne "none";
}
null_op('maint', 'update installed packages');

# Installs the packages required by the real module (from its own section), and
# then those required by this one. That is intended, see docs/config-format.md.
sub configure {
    my ($o) = get_options({}, @_);

    $svc_realpkg->configure();

    my @wanted = ();
    my @unwanted = ();
    foreach my $pkg ( split(':', $required)) {
        if ($pkg =~ /^-(.*)/) {
            # Package remove request
            push(@unwanted, $1);
        } else {
            push(@wanted, $pkg);
        }
    }
    $svc_realpkg->remove(@unwanted);
    $svc_realpkg->install(@wanted);
}

sub is_installed {
    my ($o, $pkg) = get_options({}, @_);

    return $svc_realpkg->is_installed($pkg);
}
boolean_op('is_installed');

