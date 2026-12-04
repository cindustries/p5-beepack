#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use File::Temp qw( tempdir );
use CDB_File;

use BeePack;

# save() rebuilds the file from the in-memory buffer and inserts the keys in
# string-sorted order, so the same content always gives the same file. The
# keys are picked so that insertion, numeric and string order all differ.
my @insert = qw( b 10 _ 9 B a );
my @sorted = ( '10', '9', 'B', '_', 'a', 'b' );

my $dir = tempdir( CLEANUP => 1 );
my $file = "$dir/order.bee";
{
  my $bee = BeePack->open( $file, "$file.tmp" );
  $bee->set_string( $_ => 'v'.$_ ) for @insert;
  ok( $bee->save, 'save returns true' );
  is( $bee->get('10'), 'v10', 'the pack stays usable after save' );
}

# CDB_File iterates the records in the order they were written
my $cdb = tie my %cdb, 'CDB_File', $file;
ok( $cdb, 'the saved file opens as a CDB' );
is_deeply( [ keys %cdb ], \@sorted, 'save writes the keys in string-sorted order' );

# the values reach the file as the raw MsgPack bytes: a fixstr of 'v'.$key
for my $key (@sorted) {
  my $str = 'v'.$key;
  is( $cdb{$key}, chr( 0xa0 + length $str ).$str, "value of $key is stored as MsgPack fixstr" );
}
undef $cdb;
untie %cdb;

done_testing;
