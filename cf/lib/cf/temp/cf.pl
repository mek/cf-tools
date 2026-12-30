#BRIEF: Remove old files from temporary directories
use strict;
use Cwd ();

# Removes old files from directories for temporary files. Such directories are often
# writable by any user, so this must not be tricked into removing other files, for
# example by replacing a directory with a link while this runs. So it enters each
# directory, checks that it is the right one, and only uses names without a path.

my $dirs = $this_vars->{dirs} // "";
my $days = $this_vars->{days} // "10";
my $exclude = $this_vars->{exclude} // "";

# Number of errors in this run
my $problems;

#----
# Public operations

# There is nothing to set up, but report bad settings early.
sub configure {
    my ($o) = get_options({}, @_);
    GetDirs();
}

sub maint {
    my ($o) = get_options({}, @_);
    my @dirs = GetDirs();
    my @keep = map { glob2pat($_) } split(':', $exclude);
    my $limit = time() - $days * 24*60*60;

    $problems = 0;
    opendir(my $start, ".") or die "temp: can't read current directory: $!\n";
    foreach my $dir (@dirs) {
	if (!lstat($dir)) {
	    debug("no directory $dir");
	    next;
	}
	eval {
	    chdir($dir) or die "can't enter $dir: $!\n";
	    my $real = Cwd::getcwd();
	    die "$dir is really $real - use that instead\n" if $real ne $dir;
	    CleanDir($dir, (lstat("."))[0], $limit, \@keep, $start);
	};
	my $err = $@;
	chdir($start) or die "temp: can't return to previous directory: $!\n";
	Problem($start, $start, $err) if $err;
    }
    die "temp: could not clean up everything\n" if $problems;
}
null_op('maint', 'remove old files from directories for temporary files');

#----
# Private routines

# Get directories to clean up. Refuses those where old files are normal.
sub GetDirs {
    die "temp: bad value for days: '$days' (should be a number above 0)\n"
	unless $days =~ /^\d+(\.\d+)?\z/ && $days > 0;

    my @dirs = ();
    foreach my $dir (split(':', $dirs)) {
	next if $dir eq "";
	$dir =~ s{/+}{/}g;
	$dir =~ s{(.)/\z}{$1};
	die "temp: bad directory: $dir (should be a full path)\n"
	    if $dir !~ m{^/} || $dir =~ m{/\.\.?(/|\z)};
	die "temp: refusing to clean up $dir - not a directory for temporary files\n"
	    if $dir !~ m{^(/tmp|/[^/]+/.+)\z}s
		|| $dir =~ m{^/(bin|boot|dev|etc|lib\w*|proc|sbin|sys|usr)/};
	push(@dirs, $dir);
    }
    return @dirs;
}

# Remove old files below the current directory, whose path is $path. Stays on the
# file system $dev. May end in another directory if it dies.
sub CleanDir {
    my ($path, $dev, $limit, $keep, $start) = @_;

    opendir(my $here, ".") or die "can't read $path: $!\n";
    foreach my $name (sort(readdir($here))) {
	next if $name eq "." || $name eq "..";
	next if grep { $name =~ /$_/ } @$keep;

	my @st = lstat($name);
	next if !@st;	# Removed by somebody else

	if (-d _) {
	    next if $st[0] != $dev;
	    if (!chdir($name)) {
		Problem($start, $here, "can't enter $path/$name: $!");
		next;
	    }
	    my @entered = lstat(".");
	    eval {
		die "$path/$name was replaced, skipping it\n"
		    if !@entered || "@entered[0, 1]" ne "@st[0, 1]";
		CleanDir("$path/$name", $dev, $limit, $keep, $start);
	    };
	    my $err = $@;
	    chdir($here) or die "can't return to $path: $!\n";
	    Problem($start, $here, $err) if $err;
	} elsif (-f _ || -l _) {
	    # Skip if read, written or changed since then
	    next if grep { $_ > $limit } @st[8, 9, 10];
	    InDir($start, $here, sub { markchange("removing $path/$name") });
	    next if !updating();
	    if (!unlink($name) && lstat($name)) {
		Problem($start, $here, "can't remove $path/$name");
	    }
	}
    }
}

# Report an error, and carry on
sub Problem {
    my ($start, $here, $text) = @_;
    chomp($text);
    $problems++;
    InDir($start, $here, sub { error("temp: $text") });
}

# Call function in the directory where cf was started, and return to the current one.
# Paths of cf, such as that of the log, may be relative.
sub InDir {
    my ($start, $here, $function) = @_;
    chdir($start) or die "can't return to previous directory: $!\n";
    $function->();
    chdir($here) or die "can't return to directory: $!\n";
}
