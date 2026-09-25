#!/usr/bin/perl

use strict;
use File::Basename;
use Cwd 'abs_path';
my $scriptDir = dirname(abs_path($0));

require "${scriptDir}/load_args.pl";

if ($ARGV[0] eq "--help")
{
  print STDOUT <DATA>;
  exit;
}


my $CDS_FLANK = 200;
my $SITE_LENGTH = 25;

my $POLY_A = "A" x $CDS_FLANK;

my %args = load_args(\@ARGV);

my $prefix = get_arg("prefix", "", \%args);
my $debug = get_arg("debug", 0, \%args);
my $utr_fn = get_arg("utr", "", \%args);
my $upstream_fn = get_arg("upstream", "", \%args);
my $mir_fn = get_arg("mir", "", \%args);
my $FLANK_UP = get_arg("flank_up", 0, \%args);
my $FLANK_DOWN = get_arg("flank_down", 0, \%args);
my $output_dir = get_arg("output", "", \%args);
my $DDG_AREA = get_arg("ddG_context", 70, \%args);
my $use_stab = get_arg("stab", 0, \%args);
my $limit = get_arg("limit", "", \%args);

if ($output_dir ne "")
{
	$output_dir .= "/";
}

my $echoed_pt_args = 
  echo_arg_quoted("l", \%args) .
  echo_arg_quoted("gu", \%args) .
  echo_arg_quoted("m", \%args) .
  echo_arg_quoted("loop", \%args);

if ($utr_fn eq "") { die "Must provide UTR fasta file.\n"; }
if ($mir_fn eq "") { die "Must provide microRNA fasta file.\n";}

## Step 0: Prepare extended UTR sequences

if ($use_stab)
{
	dsystem ("cp $utr_fn ${prefix}tmp_utr_stab");
	dsystem ("cp $mir_fn ${prefix}tmp_mir_stab");	
}
else
{
	dsystem ("cat $utr_fn | ${scriptDir}/dos2unix.pl | ${scriptDir}/fasta2stab.pl > ${prefix}tmp_utr_stab");
	dsystem ("cat $mir_fn | ${scriptDir}/dos2unix.pl | ${scriptDir}/fasta2stab.pl > ${prefix}tmp_mir_stab");
}

if ($upstream_fn eq "")
{
	dsystem ("cat ${prefix}tmp_utr_stab " .
			 "| cut -f 1 " .
			 "| ${scriptDir}/add_column.pl -s $POLY_A " .
			 "> ${prefix}tmp_prefix;");
}
else
{
	if ($use_stab)
	{
		dsystem ("cp $upstream_fn ${prefix}tmp_upstream_stab");
	}
	else
	{
		dsystem ("cat $upstream_fn | ${scriptDir}/fasta2stab.pl > ${prefix}tmp_upstream_stab");
	}
	
	dsystem ("cat ${prefix}tmp_utr_stab " .
			 "| cut -f 1 " .
			 "| ${scriptDir}/add_column.pl -s $POLY_A " .
			 "| ${scriptDir}/join.pl -o A - ${prefix}tmp_upstream_stab " .
			 "| ${scriptDir}/merge_columns.pl -1 1 -2 2 " .
			 "> ${prefix}tmp_ext_utr;");
	
	dsystem ("cat ${prefix}tmp_ext_utr " .
			 "| ${scriptDir}/stab2length.pl " .
			 "| ${scriptDir}/cut.pl -f 1,1,2,2 " .
			 "| ${scriptDir}/modify_column.pl -c 2 -s " . ($CDS_FLANK-1) . " " .
			 "> ${prefix}tmp_ext_utr_pos");
			 
	dsystem ("cat ${prefix}tmp_ext_utr " .
			 "| ${scriptDir}/extract_sequence.pl -f ${prefix}tmp_ext_utr_pos " .
			 "> ${prefix}tmp_prefix");
}

my $ext_utr_fn = $output_dir . $prefix . "ext_utr.stab";

dsystem ("${scriptDir}/join.pl ${prefix}tmp_prefix ${prefix}tmp_utr_stab " .
         "| ${scriptDir}/add_column.pl -s $POLY_A " .
         "| ${scriptDir}/merge_columns.pl -1 1 -2 2 " .
         "| ${scriptDir}/merge_columns.pl -1 1 -2 2 " .
         "> " . $ext_utr_fn);



## Step 1: Search potential targets

print STDERR "Finding potential targets...\n";
dsystem ("${scriptDir}/find_potential_mirna_targets.pl ${prefix}tmp_utr_stab -f ${prefix}tmp_mir_stab $echoed_pt_args > ${prefix}tmp_pt");

my $n_potential_targets = `wc -l ${prefix}tmp_pt | sed 's/^ *//g' | cut -f 1 -d ' '`;
if (length($limit) > 0 and $n_potential_targets > $limit)
{
  dsystem ("/bin/rm -rf ${prefix}tmp_prefix ${prefix}tmp_ext_utr ${prefix}tmp_ext_utr_pos ${prefix}tmp_prefix ${prefix}tmp_pt ${prefix}tmp_utr_stab ${prefix}tmp_mir_stab ${prefix}tmp_upstream_stab");
	exit(1);
}

## Step 2: Compute site scores
my $file_outputTXT = "${prefix}output4RNAddG_compute_CPP";
print STDERR "Computing site scores...\n";
dsystem ("cat ${prefix}tmp_pt " .
                 "| ${scriptDir}/join.pl -1 2 - $ext_utr_fn " .
                 "| ${scriptDir}/cut.pl -f 1-9,11- " .
                 "| ${scriptDir}/modify_column.pl -c 2,3 -a $CDS_FLANK " .
                 "> " . $file_outputTXT );
#cpp:
dsystem ("${scriptDir}/RNAddG_compute_CPP $file_outputTXT -prefix ${prefix} -ddgarea $DDG_AREA -upstream_rest $FLANK_UP -downstream_rest $FLANK_DOWN " .
#                "| ${scriptDir}/RNAddG_compute.pl -ddgarea $DDG_AREA -upstream_rest $FLANK_UP -downstream_rest $FLANK_DOWN " .
                 "| ${scriptDir}/modify_column.pl -c 2,3 -s $CDS_FLANK " .
                 "| ${scriptDir}/modify_column.pl -c 9,10,11,12,13,14 -m '\"-1\"' " .
                 "| ${scriptDir}/cut.pl -f 1-15,14 " .
                 "| ${scriptDir}/modify_column.pl -c 15 -sc 14 " .
                 "| ${scriptDir}/cut.pl -f 1-12,14-16,13 " .
                 "| ${scriptDir}/modify_column.pl -c 9,10,11,12,13,14,15 -p 2 -m '\"-1\"' " .
                 "| ${scriptDir}/cap.pl \"UTR,microRNA,Start,End,Seed,Mismatches,G:U,Loop,Site size,dGduplex,dG5,dG3,dG0,dG1,dGopen,ddG\" " .
                 "> " . $output_dir . $prefix . "pita_results.tab");

## Clean up
if (not ($debug))
{
	dsystem ("/bin/rm -rf ${prefix}tmp_prefix ${prefix}tmp_ext_utr ${prefix}tmp_ext_utr_pos ${prefix}tmp_prefix ${prefix}tmp_pt ${prefix}tmp_utr_stab ${prefix}tmp_mir_stab ${prefix}tmp_upstream_stab $file_outputTXT ${prefix}tmp_seqfile1 ${prefix}tmp_seqfile2");
}

exit (0);


sub dsystem {

        my $cmd = $_[0];

        if ($debug) { print STDERR "Executing $cmd\n"; }
        system ($cmd);
        if ($? != 0)
        {
                die ("Command failed with exit status " . ($? >> 8) . ": $cmd\n");
        }
        
}


__DATA__
syntax: ${scriptDir}/pita_run.pl [OPTIONS]

Execute the PITA algorithm for identifying and scoring microRNA target sites.

options:
    -utr <filename>:      fasta file containing the UTRs to be scanned
    -mir <filename>:      fasta file containing the microRNA sequences
    -upstream <filename>: fasta file containing the upstream sequence for each UTR. The IDs
                          in should match the IDs found int the UTR file. If less 200 bp are
                          given (or if no file is given), it is padded with Poly-A.
    -stab:                All input files (utr, mir, upstream) are assumed to be stab files
                          rather than fasta files
                          
    -flank_up <bp>
    -flank_down <bp>:     Flank requirement in basepairs (default: zero for both)
    
    -ddG_context <bp>:    Number of bases upstream and downstream for target site that are
                          taken into account when folding the UTR (default: 70)
                          
    -output <directory>:  Path to where output files should be placed (default: current directory)
    -prefix <string>:     Add the string as a prefix to the output files (pita_results.tab and ext_utr.stab)
    -limit  <num>:        Limit the run to <num> potential targets (optional, no limit by default). Exits if limit is reached.
    -debug                Run in debug mode (leave untouched tmp files)

    
    
    Seed matching parameters:
    
    -l <num1-num2>:       Search for seed lengths of num1,...,num2 to the MicroRNA (default: 6-8)

    -gu <nums>:           Lengths for which G:U wobbles are allowed and number of allowed wobbles.
                          Format of nums: <length;num G:U>,<length;num G:U>,... (default: 6;0,7;1,8;1)

    -m <nums>:            Lengths for which mismatches are allowed and number of allowed mismatches
                          Format of nums: <length;num mismatches>,<length;num mismatches>,...
                          (default: 6;0,7;0,8;1)

    -loop <nums>:         Lengths for which a single loop in either the target or the microrna is allowed
                          Format of nums: <length>,<length>,... (default: none)
