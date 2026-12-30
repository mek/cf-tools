#BRIEF: Manage packages with apt and dpkg (Debian and Ubuntu)
use strict;
use File::Basename;

my $name = $this_vars->{name} // "aptpkg";
my $required = $this_vars->{required} // "";
my $reltag = $this_vars->{reltag} // "__UNMANAGED";
my $vardir = "/var/lib/$name";
my $dpkgdir = "/var/lib/dpkg";
my $now = sprintf "%02d:%02d.%02d%02d%02d", 
    ((localtime)[2], (localtime)[1], (localtime)[4]+1, (localtime)[3], (localtime)[5]%100);

# Hash key by package name - value is always 1. Has entry for each installed
# package.
my %installed = ();

# Timestamp when $isntalled was collected.
my $installed_mtime = -1;

# Architecture of this system, once it is known.
my $native_arch;

#----
# Public operations

sub install {
    my ($o, @packages) = get_options({}, @_);

    my @wanted = ();
    my @unwanted = ();

    foreach my $pkg (@packages) {
	if ($pkg =~ /^-(.*)/) {
	    # Package remove request
	    $pkg = $1;
	    if (is_installed($pkg)) {
		push(@unwanted, $1);
	    }
	} else {
	    if (!is_installed($pkg)) {
		push(@wanted, $pkg);
	    }
	}
    }

    if (scalar(@wanted)) {
      # Get list of installed packages.
      # `dpkg -l | awk '{ print $2,"-",$3 }' > $vardir/pkgs.$now`;

	# !!! divert warnings about unreachable servers?
	run('apt-get', '-y', 'install', @wanted);
	if (!updating()) {
	    foreach my $pkg (@wanted) {
		$installed{PackageKey($pkg)} = 1;
	    }
	} else {
	    $installed_mtime = -1;
	}
    }
    if (scalar(@unwanted)) {
	# !!! divert warnings about unreachable servers?
	run('apt-get', '-y', '--purge', 'remove', @unwanted);
	run('apt-get', '-y', 'autoremove');
	run('apt-get', '-y', 'clean');
	if (!updating()) {
	    foreach my $pkg (@unwanted) {
		delete $installed{PackageKey($pkg)};
	    }
	} else {
	    $installed_mtime = -1;
	}
    }

}
null_op('install', 'install packages');

sub remove {
    my ($o, @packages) = get_options({}, @_);
    my @to_remove = map { "-$_" } grep { is_installed($_) } @packages;
    return unless scalar(@to_remove);
    install('--', @to_remove);
}
null_op('remove', 'remove packages');

# Update installed packages. Only "all" (default) is supported.
sub upgrade {
    my ($o, $kind) = get_options({}, @_);
    $kind = "all" unless defined $kind;
    die "aptpkg: bad kind of updates: $kind (should be all or security)\n"
	unless $kind =~ /^(all|security)\z/;
    die "aptpkg: can't limit updates to security - use unattended-upgrades for that\n"
	if $kind eq "security";

    # Never ask anything. Keep configuration files that were changed here.
    local $ENV{DEBIAN_FRONTEND} = 'noninteractive';
    run('apt-get', 'update');
    run('apt-get', '-y', '-o', 'Dpkg::Options::=--force-confdef',
	'-o', 'Dpkg::Options::=--force-confold', '--with-new-pkgs', 'upgrade');
}
null_op('upgrade', 'update installed packages');

sub configure {
    my ($o) = get_options({}, @_);
    if ($reltag ne "__UNMANAGED") {
        baseInstall();
    }
    install('--', split(':', $required));
}

# Get key of a package in %installed. Some packages are listed with their
# architecture, such as "libc6:amd64". It can be left out if it is the one of this
# system, but "libc6:i386" is a different package there.
sub PackageKey {
    my ($pkg) = @_;
    if ($pkg =~ /^(.+):([^:]+)$/) {
	my ($name, $arch) = ($1, $2);
	if (!defined $native_arch) {
	    ($native_arch) = split(" ", read_command('dpkg', '--print-architecture'));
	}
	return $name if $arch eq $native_arch;
    }
    return $pkg;
}

sub is_installed {
    my ($o, $pkg) = get_options({}, @_);

    my $dpkg_mtime =  fileinfo("$dpkgdir/status")->mtime;
    if ($installed_mtime != $dpkg_mtime) {
	# Start over, so that removed packages are forgotten
	%installed = ();
	my $out = read_command('dpkg', '-l', '*');
	foreach my $line (split("\n", $out)) {
	    # Installed packages have status "ii"
	    $installed{PackageKey($1)} = 1 if $line =~ /^ii\s+(\S+)/;
	}
	$installed_mtime = $dpkg_mtime;
    }

    # Return true if package list has line matching desired packages.
    return ($installed{PackageKey($pkg)});
}
boolean_op('is_installed');

sub baseInstall {
    my $initial = changes();

    copy(-user=>"root", -mode=>"644", '-newtime',
        "$this_dir/sources.list",
        "/etc/apt/sources.list");

    if (changes($initial)) {
       run('apt-get', 'clean');
       run('apt-get', 'update');
    }
}

