package App::Writer;
use strict;
use warnings;
use Image::ExifTool;
use Encode ();
require 'Image/ExifTool/Writer.pl';

sub _hex {
    my $s = defined($_[0]) ? "$_[0]" : '';
    $s = Encode::encode('UTF-8', $s) if Encode::is_utf8($s);
    return unpack('H*', $s);
}
sub _error { return "ERR\t" . _hex($_[0] // 'Unknown error'); }
sub _unhex { return pack('H*', $_[0]); }
sub _text {
    my ($value) = @_;
    return '' unless defined $value;
    if (ref($value) eq 'ARRAY') { return join(', ', map { defined($_) && !ref($_) ? "$_" : '[complex value]' } @$value); }
    return '[binary or structured data]' if ref($value);
    return "$value";
}
sub read_metadata {
    my ($source) = @_;
    my $tool = Image::ExifTool->new;
    $tool->Options(Duplicates => 1, Charset => 'UTF8');
    return _error('Unable to read file: ' . ($tool->GetValue('Error') // 'unsupported or invalid file'))
        unless $tool->ExtractInfo($source);
    my $error = $tool->GetValue('Error');
    return _error($error) if defined($error) && length($error);
    my $type = $tool->GetValue('FileType') // '';
    my $warning = $tool->GetValue('Warning') // '';
    my $writable = Image::ExifTool::CanWrite($source) ? 1 : 0;
    my @lines = ("OK\t" . _hex($type) . "\t$writable\t" . _hex($warning));
    my $info = $tool->GetInfo();
    for my $key (sort keys %$info) {
        next if $key eq 'Error' || $key eq 'Warning';
        my $name = Image::ExifTool::GetTagName($key);
        my $group = $tool->GetGroup($key, 1) // '';
        my $v = $tool->GetValue($key);
        my $value = _text($v);
        my $eligible = $writable && !ref($v) && length($value) <= 8192 &&
            $group =~ /\A[A-Za-z][A-Za-z0-9_-]*\z/ && $name =~ /\A[A-Za-z][A-Za-z0-9_-]*\z/ &&
            $group !~ /\A(?:File|System|ExifTool|Composite)\z/i &&
            Image::ExifTool::IsWritable("$group:$name");
        push @lines, join("\t", 'TAG', _hex($group), _hex($name), _hex($tool->GetDescription($key)), _hex($value), $eligible ? 1 : 0);
    }
    return join("\n", @lines);
}
sub write_metadata {
    my ($source, $destination, $changes) = @_;
    return _error('Destination already exists') if -e $destination;
    return _error('Source and destination must be different') if $source eq $destination;
    return _error('ExifTool cannot write this file type') unless Image::ExifTool::CanWrite($source);
    my $tool = Image::ExifTool->new;
    $tool->Options(Charset => 'UTF8');
    my $n = 0;
    for my $line (split /\n/, ($changes // '')) {
        my ($taghex, $valhex) = split /\t/, $line, -1;
        return _error('Invalid edit payload') unless defined($valhex) && $taghex =~ /\A(?:[0-9a-f]{2})+\z/ && $valhex =~ /\A(?:[0-9a-f]{2})*\z/;
        my $tag = _unhex($taghex);
        my $value = _unhex($valhex); # ExifTool's UTF8 charset accepts UTF-8 bytes
        return _error('Invalid or disallowed tag') unless $tag =~ /\A[A-Za-z][A-Za-z0-9_-]*:[A-Za-z][A-Za-z0-9_-]*\z/ && $tag !~ /\A(?:File|System|ExifTool|Composite):/i;
        my ($count, $error) = $tool->SetNewValue($tag, $value);
        return _error("Cannot set $tag: " . ($error // 'not writable')) unless $count;
        ++$n;
    }
    return _error('No changes to write') unless $n;
    my $result = $tool->WriteInfo($source, $destination);
    return _error('Write failed: ' . ($tool->GetValue('Error') // 'unknown error')) unless $result;
    return _error('ExifTool wrote a copy but did not change any metadata') if $result == 2;
    my $warning = $tool->GetValue('Warning') // '';
    return _error("ExifTool warning; output not confirmed: $warning") if length $warning;
    return 'OK';
}
1;
