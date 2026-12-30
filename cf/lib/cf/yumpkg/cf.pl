#BRIEF: Manage packages with yum and dnf (Fedora, RHEL and clones)
use strict;
use File::Basename;

my $name = $this_vars->{name} // "yumpkg";
my $required = $this_vars->{required} // "";
my $reltag = $this_vars->{reltag} // "__UNMANAGED";
my $environ = $this_vars->{environ} // "centos";
my $svc_account = get_module($this_vars->{svc_account} // "account");

my $vardir = "/var/lib/$name";
my $rpmdir = "/var/lib/rpm";
my $now = sprintf "%02d:%02d.%02d%02d%02d",
    ((localtime)[2], (localtime)[1], (localtime)[4]+1, (localtime)[3], (localtime)[5]%100);

# Hash key by package name - value is always 1. Has entry for each installed
# package.
my %installed = ();

# State of the rpm database when %installed was collected.
my $installed_stamp;

# Does %installed include groups?
my $groups_loaded = 0;

# Is yum really dnf5? Undefined until checked.
my $is_dnf5;

my $major_ver = getos("version");
$major_ver =~ s/([0-9]+)\.?.*/$1/;

# Define translations for rpms that have changed names across versions. Each major
# OS version has a hash mapping common name to the name used on that version.
my %rpm_map = (
    '4'=> {
	'rpmbuild'=>'rpm-build',
	'dmidecode'=>'kernel-utils',
    },
    '5'=> {
    },
);

sub RealInstall {
    my ($o, @packages) = get_options({}, @_);

    my @wanted = ();
    my @groups_wanted = ();
    my @unwanted = ();
    my @groups_unwanted = ();
    my $aide = 0;

    foreach my $pkg (@packages) {
        if ($pkg =~ /^-(.*)/) {
            # Package remove request
            $pkg = TranslatePackage($1);
            if (is_installed($pkg)) {
                if ($pkg =~ /^@(.*)/) {
                    push(@groups_unwanted, $1);
                } else {
                    push(@unwanted, $pkg);
                }
            }
        } else {
            $pkg = TranslatePackage($pkg);
            if (!is_installed($pkg)) {
                if ($pkg =~ /^@(.*)/) {
                    push(@groups_wanted, $1);
                } else {
                    push(@wanted, $pkg);
                }
            }
        }
    }

    if (scalar(@wanted) || scalar(@groups_wanted)) {
        SavePackageList();

        $aide = check_aide();

        # !!! divert warnings about unreachable servers?
        if (scalar(@wanted)) {
            run('yum', '-y', 'install', @wanted);
        }
        if (scalar(@groups_wanted)) {
            run('yum', '-y', GroupCommand('install'), @groups_wanted);
        }
        if (!updating()) {
            # Fake out rpm inventory.
            foreach my $pkg (@wanted) {
                $installed{$pkg} = 1;
            }
            foreach my $pkg (@groups_wanted) {
                $installed{"\@$pkg"} = 1;
            }
        } else {
            $installed_stamp = undef;
        }
    }
    if (scalar(@unwanted) || scalar(@groups_unwanted)) {
        if (!$aide) {
            $aide = check_aide();
        }
        # !!! divert warnings about unreachable servers?
        if (scalar(@unwanted)) {
            run('yum', '-y', 'remove', @unwanted);
        }
        if (scalar(@groups_unwanted)) {
            run('yum', '-y', GroupCommand('remove'), @groups_unwanted);
        }
        if (!updating()) {
            # Fake out rpm inventory.
            foreach my $pkg (@unwanted) {
                delete $installed{$pkg};
            }
            foreach my $pkg (@groups_unwanted) {
                delete $installed{"\@$pkg"};
            }
        } else {
            $installed_stamp = undef;
        }
    }

    RestartAide() if $aide && updating();
}

# Save a list of all packages, to be able to find out what was changed.
sub SavePackageList {
    directory(-user=>'root', -group=>'root',
               -mode=>"755", "/var/lib/yumpkg");
    `rpm -qa > /var/lib/yumpkg/pkgs.$now` if updating();
}

# Accept the current state of the system in the AIDE database
sub RestartAide {
    # End any running `aide reinit`'s (most likely from previous yumpkg)
    my $out = read_command("ps -eo pid,cmd");
    for(split(/\n/, $out)){
        if ( $_ =~ 'aidemgr.*reinit') {
            # A reinit is in progress, end it.
            my @parts = split(' ', $_);
            Cf::Info("Gracefully ending currently running 'aide reinit'");
            kill(10, $parts[0]); # aidemgr will take it from here
        }
    }

    Cf::Info("Resetting AIDE database (background process)");
    markchange("running: aidemgr --nocheck reinit");

    # Fork and exec directly - no shell, no shell background operator.
    # The old code passed the aidemgr reinit command with a trailing
    # shell & as a single string to run(); exec() routes single
    # strings containing shell metacharacters through /bin/sh.
    my $pid = fork();
    die "can't fork: $!" unless defined $pid;
    if ($pid == 0) {
        # Child: disconnect stdio and exec aidemgr in list form.
        open(STDIN, '<', '/dev/null') or die "can't read /dev/null: $!";
        open(STDOUT, '>', '/dev/null') or die "can't write /dev/null: $!";
        open(STDERR, '>&', STDOUT) or die "can't dup stdout: $!";
        exec('aidemgr', '--nocheck', 'reinit');
        die "cant exec aidemgr: $!";
    }
    # Parent: deliberately does not wait - aidemgr runs in the
    # background and is reparented to init (which reaps it) when
    # this process exits.
}

#----
# Public operations

sub install {
    $this_svc->require();
    RealInstall(@_);
}
null_op('install', 'install packages');

sub remove {
    my ($o, @packages) = get_options({}, @_);
    my @to_remove = map { "-$_" } grep { is_installed($_) } @packages;
    return unless scalar(@to_remove);
    RealInstall('--', @to_remove);
}
null_op('remove', 'remove packages');

# Update installed packages: "all" (default), or only with "security" fixes.
sub upgrade {
    my ($o, $kind) = get_options({}, @_);
    $kind = "all" unless defined $kind;
    die "yumpkg: bad kind of updates: $kind (should be all or security)\n"
        unless $kind =~ /^(all|security)\z/;

    SavePackageList();
    my $aide = check_aide();
    my $stamp = RpmStamp();
    run('yum', '-y', 'upgrade', $kind eq "security" ? ('--security') : ());
    RestartAide() if $aide && RpmStamp() ne $stamp;
}
null_op('upgrade', 'update installed packages: all or security');

sub configure {
    $svc_account->require();
    my ($o) = get_options({}, @_);
    if ($reltag ne "__UNMANAGED") {
        BaseInstall();
    }

    # Important to start with "--" - otherwise if the first required package
    # is a negation (-PACKAGENAME) it will be interpreted as an option to
    # install.
    RealInstall('--', split(':', $required));
}

sub is_installed {
    my ($o, $pkg) = get_options({}, @_);

    $pkg = TranslatePackage($pkg);

    my $stamp = RpmStamp();
    if (!defined $installed_stamp || $installed_stamp ne $stamp) {
        # Start over, so that removed packages are forgotten
        %installed = ();
        $groups_loaded = 0;

        # Populate installed with installed packages
        my $out = read_command('rpm', '-qa', '--qf', "%{NAME}.%{ARCH}/");
        chomp($out);
        foreach my $line (split("/", $out)) {
	    # Flag installed with the architecture suffix
            $installed{$line} = 1;

	    # Flag installed without architecture suffix too (usually
	    # packages are requested without a specific architecture).
	    $line =~ s/\.\w+$//;
            $installed{$line} = 1;
        }
        $installed_stamp = $stamp;
    }

    # Listing groups is slow, so only do it when asked about one.
    # Groups have an '@' prepended to protect against collisions.
    if ($pkg =~ /^@/ && !$groups_loaded) {
        foreach my $group (InstalledGroups()) {
            $installed{"\@$group"} = 1;
        }
        $groups_loaded = 1;
    }

    # Return true if package list has line matching desired packages.
    return ($installed{$pkg});
}
boolean_op('is_installed');

# Returns true if aide db can be reinitialized after pkg changes are made
sub check_aide {
    # Use result from previous check if available
    my $saved_aide = $ENV{CHECK_AIDE_RESULT};
    # Check if it's both present and sane
    if ($saved_aide eq 0 || $saved_aide eq 1 ) {
        return $saved_aide;
    }

    $ENV{CHECK_AIDE_RESULT} = 0;
    if (!fileinfo("/var/lib/cf/groups")->exist()) {
        return 0;
    }
    my $out = read_file("/var/lib/cf/groups");
    if (!updating() || !is_installed("aide") || $out !~ /^aide$/m) {
        return 0;
    }

    Cf::Info("Checking for AIDE alerts before yumpkg changes. This will take a few minutes.");
    Cf::Info("running aide --check");
    `aidemgr check > /dev/null 2>&1`;
    my $exit_val = $? >> 8;
    if ($exit_val != 0) {
        return 0;
    }
    $ENV{CHECK_AIDE_RESULT} = 1;
    return 1;
}

#--------
# Private routine

# Describe the state of the rpm database. Changes when packages are installed
# or removed. Which of these files exist depends on the version of rpm.
sub RpmStamp {
    my $stamp = "";
    foreach my $file ('Packages', 'Packages.db', 'rpmdb.sqlite',
            'rpmdb.sqlite-wal') {
        my $info = fileinfo("$rpmdir/$file");
        if ($info->exist()) {
            $stamp .= join(":", $file, $info->mtime, $info->size) . "/";
        }
    }
    return $stamp;
}

# On newer systems yum is a link to dnf5, which has other group commands.
sub IsDnf5 {
    if (!defined $is_dnf5) {
        $is_dnf5 = (read_command('-quiet', 'yum', '--version') =~ /^dnf5\b/) ? 1 : 0;
    }
    return $is_dnf5;
}

# Get yum arguments to install or remove groups. "yum group install" is not
# known by old versions of yum, and "yum groupinstall" not by dnf5.
sub GroupCommand {
    my ($action) = @_;
    return IsDnf5() ? ('group', $action) : ("group$action");
}

# Get names and aliases of installed groups.
sub InstalledGroups {
    my @yum = ('-quiet', 'env', 'LC_ALL=C', 'yum');
    if (IsDnf5()) {
        # Without --hidden groups such as "core" are left out
        return ParseGroupTable(
            read_command(@yum, 'group', 'list', '--installed', '--hidden') .
            read_command(@yum, 'environment', 'list', '--installed'));
    }
    # CentOS 4 yum doesn't have group aliases
    my $has_alias = ($major_ver ne '4');
    my @list = $has_alias ? ('-v', 'grouplist', 'hidden') : ('grouplist');
    return ParseGroupList(read_command(@yum, @list), $has_alias);
}

# Parse the group list of dnf5, a table with columns: ID, Name, Installed
sub ParseGroupTable {
    my ($out) = @_;
    my @groups = ();
    foreach my $line (split("\n", $out)) {
        if ($line =~ /^(\S+)\s+(.*?)\s+yes\s*$/) {
            push(@groups, $1, $2);
        }
    }
    return @groups;
}

# Parse the group list of yum and dnf4. It has a heading for each kind of
# group, followed by indented lines with: NAME (ALIAS)
sub ParseGroupList {
    my ($out, $has_alias) = @_;
    my @groups = ();
    my $in_installed = 0;
    foreach my $line (split("\n", $out)) {
        if ($line =~ /^\S/) {
            $in_installed = ($line =~ /^Installed (.* )?Groups:/i);
        } elsif ($in_installed && $line =~ /^\s+(\S.*?)\s*$/) {
            my $group = $1;
            if ($has_alias && $group =~ /^(.*) \(([^()]*)\)( \[.*\])?$/) {
                push(@groups, $1, $2);
            } else {
                push(@groups, $group);
            }
        }
    }
    return @groups;
}

sub TranslatePackage($) {
    my ($pkg) = @_;

    my $newpkg = $rpm_map{$major_ver}->{$pkg} || $pkg;
    return $newpkg;
}

sub BaseInstall {
    copy(-user=>"root", -mode=>"644", '-newtime',
        "$this_dir/$environ-default/yum.conf",
        "/etc/yum.conf");

    copy(-user=>"root", -mode=>"644", -recurse=>1, '-newtime',
        "$this_dir/rpm-gpg",
        "/etc/pki/rpm-gpg");

    my $initial = changes();

    # Set release tag in repo files:
    # Since the repo files on cf with "<reltag>" in them are not going to
    # match the files on the host, they must be altered prior to copying
    # (writing) them so that they are not continually re-transferred.
    foreach my $file (<$this_dir/$environ-default/yum.repos.d/*>) {
        if (-f $file) { # it should always be, but check anyways
            my $body = read_file($file);
            $reltag = quotemeta($reltag); # prevent a very unlikely crash
            $body =~ s/<reltag>/$reltag/g;
            my $basename = basename($file);
            writefile('-follow', -user=>"root", -mode=>"644",
                "/etc/yum.repos.d/$basename", $body);
        }
    }

    # do the same as above for the plugin configuration files
    foreach my $file (<$this_dir/$environ-default/pluginconf.d/*>) {
        if (-f $file) { # it should always be, but check anyways
            my $body = read_file($file);
            $reltag = quotemeta($reltag); # prevent a very unlikely crash
            $body =~ s/<reltag>/$reltag/g;
            my $basename = basename($file);
            writefile('-follow', -user=>"root", -mode=>"644",
                "/etc/yum/pluginconf.d/$basename", $body);
        }
    }

    if (changes($initial)) {
       run("yum", "clean", "all");
    }
}
