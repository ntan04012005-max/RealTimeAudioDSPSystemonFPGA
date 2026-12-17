/* Quartus Prime Version 25.1std.0 */
JedecChain;
	FileRevision(JESD32A);
	DefaultMfr(6E);

	P ActionCode(Ign)
		Device PartName(SOCVHPS) MfrSpec(OpMask(0));
	P ActionCode(Cfg)
		Device PartName(5CSXFC6D6F31) Path("output_files/") File("wavegen.sof") MfrSpec(OpMask(1));

ChainEnd;

AlterBegin;
	ChainType(JTAG);
AlterEnd;
