#BRIEF: Manage packages with Homebrew on macOS
use strict;

my $required = $this_vars->{required} // "";

# Hash keyed by package name - value is always 1. Has entry for each installed
# formula.
my %installed = ();

# Timestamp when %installed was collected.
my $installed_mtime = -1;

# Path to Homebrew Cellar, where formulae are installed. Cached after first
# detection. Empty string if brew is not available.
my $cellar;

#----
# Internal helpers

# Find the Homebrew Cellar directory. Returns empty string if brew is not
# installed or not in PATH.
sub _find_cellar {
    # Don't cache empty result — brew may be installed later in the session.
    return $cellar if defined $cellar && $cellar ne '';

    my $out = eval { read_command('brew', '--cellar') };
    if ($@ || !defined $out) {
        $cellar = '';
    } else {
        chomp($out);
        $cellar = $out;
    }
    return $cellar;
}

# Refresh the installed package cache from 'brew list'. Cache is invalidated
# by the Cellar directory mtime.
sub _refresh_installed {
    my $c = _find_cellar();
    return if $c eq '';

    # Use lstat directly — fileinfo() caches forever and never sees mtime
    # changes. Default to 0 for nonexistent Cellar (fresh brew install).
    my @st = lstat($c);
    my $mtime = @st ? $st[9] : 0;
    return if $installed_mtime == $mtime;

    %installed = ();
    my $out = eval { read_command('brew', 'list') };
    if (!$@ && defined $out) {
        chomp($out);
        foreach my $line (split("\n", $out)) {
            next if $line =~ /^\s*$/;
            $installed{$line} = 1;
        }
    }
    $installed_mtime = $mtime;
}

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
		push(@unwanted, $pkg);
	    }
	} else {
	    if (!is_installed($pkg)) {
		push(@wanted, $pkg);
	    }
	}
    }

    if (scalar(@wanted)) {
	run('brew', 'install', @wanted);
	if (!updating()) {
	    foreach my $pkg (@wanted) {
		$installed{$pkg} = 1;
	    }
	}
    }
    if (scalar(@unwanted)) {
	run('brew', 'uninstall', @unwanted);
	if (!updating()) {
	    foreach my $pkg (@unwanted) {
		delete $installed{$pkg};
	    }
	}
    }
}
null_op('install', 'install packages');

sub remove {
    my ($o, @packages) = get_options({}, @_);

    my @unwanted = grep { is_installed($_) } @packages;
    return unless scalar(@unwanted);

    run('brew', 'uninstall', @unwanted);
    if (!updating()) {
	foreach my $pkg (@unwanted) {
	    delete $installed{$pkg};
	}
    }
}
null_op('remove', 'remove packages');

# Update installed packages. Only "all" (default) is supported.
sub upgrade {
    my ($o, $kind) = get_options({}, @_);
    $kind = "all" unless defined $kind;
    die "brew: bad kind of updates: $kind (should be all or security)\n"
	unless $kind =~ /^(all|security)\z/;
    die "brew: can't limit updates to security\n" if $kind eq "security";

    run('brew', 'upgrade');
}
null_op('upgrade', 'update installed packages');

sub configure {
    my ($o) = get_options({}, @_);
    install('--', split(':', $required));
}

sub is_installed {
    my ($o, $pkg) = get_options({}, @_);

    _refresh_installed();
    return ($installed{$pkg});
}
boolean_op('is_installed');
