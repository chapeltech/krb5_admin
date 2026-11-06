#!/usr/bin/perl

use strict;
use warnings;
use Test::More;
use JSON;
use Krb5Admin::CLI;
use Krb5Admin::ForkClient;

$ENV{KRB5_CONFIG} = './t/krb5.conf';
my $kmdb = Krb5Admin::ForkClient->new({config => './t/krb5_admind.conf'},
    CREDS => 'admin_user@TEST.REALM');
my $output = '';
open(my $out, '>', \$output) or die $!;
my $cli = Krb5Admin::CLI->new(out => $out, err => $out);
$cli->set_obj($kmdb);
my $principal = 'HTTP/session-enctypes.test.realm@TEST.REALM';

my $gend = $kmdb->genkeys('create', $principal, 1, 18, 17, 20, 19);
$kmdb->create($principal, public => $gend->{public}, enctypes => [18, 17, 20, 19]);
my $query = $kmdb->query($principal);
is_deeply($query->{session_enctypes}, [18, 17, 20, 19],
    'Query returns all supported session enctypes');

is($cli->run_cmd('query', $principal), 0, 'Human-readable query succeeds');
like($output, qr/Session enctypes:.*aes256-cts, aes128-cts, aes256-cts-hmac-sha384-192/,
    'Human-readable query displays session enctypes');
$output = '';
seek($out, 0, 0) or die $!;
$cli->{json} = 1;
my $stdout = select($out);
my $status = $cli->run_cmd('query', $principal);
select($stdout);
is($status, 0, 'JSON query succeeds');
is_deeply(decode_json($output)->{session_enctypes}, [18, 17, 20, 19],
    'JSON query preserves session enctypes');

done_testing();
