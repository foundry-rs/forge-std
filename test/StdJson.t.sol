// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.13 <0.10.0;

import {Test, stdJson} from "../src/Test.sol";

contract StdJsonTest is Test {
    using stdJson for string;

    string root;
    string path;

    function setUp() public {
        root = vm.projectRoot();
        path = string.concat(root, "/test/fixtures/test.json");
    }

    struct SimpleJson {
        uint256 a;
        string b;
    }

    struct NestedJson {
        uint256 a;
        string b;
        SimpleJson c;
    }

    function test_readJson() public view {
        string memory json = vm.readFile(path);
        assertEq(json.readUint(".a"), 123);
    }

    // Regression test for https://github.com/foundry-rs/forge-std/issues/592
    // `parseRaw` infers a value's type, encoding a 20-byte hex string as an `address` and a
    // 32-byte one as a `bytes32`. Reading either back as `bytes` reverts, which is how
    // `readBytes` broke when it decoded `parseRaw` output instead of calling
    // `vm.parseJsonBytes`. Pin the lengths on both sides of each inference boundary.
    function test_ReadBytesAtInferredTypeLengths() public pure {
        string memory nineteen = '{"a":"0x00000000000000000000000000000000000000"}';
        assertEq(nineteen.readBytes(".a"), hex"00000000000000000000000000000000000000");

        string memory twentyZeros = '{"a":"0x0000000000000000000000000000000000000000"}';
        assertEq(twentyZeros.readBytes(".a"), hex"0000000000000000000000000000000000000000");

        string memory twentyAddressShaped = '{"a":"0x4bf5122f344554c53bde2ebb8cd2b7e3d1600ad6"}';
        assertEq(twentyAddressShaped.readBytes(".a"), hex"4bf5122f344554c53bde2ebb8cd2b7e3d1600ad6");

        string memory twentyOne = '{"a":"0x000000000000000000000000000000000000000000"}';
        assertEq(twentyOne.readBytes(".a"), hex"000000000000000000000000000000000000000000");

        string memory thirtyOne = '{"a":"0x00000000000000000000000000000000000000000000000000000000000012"}';
        assertEq(thirtyOne.readBytes(".a"), hex"00000000000000000000000000000000000000000000000000000000000012");

        string memory thirtyTwo = '{"a":"0x4bf5122f344554c53bde2ebb8cd2b7e3d1600ad64bf5122f344554c53bde2ebb"}';
        assertEq(thirtyTwo.readBytes(".a"), hex"4bf5122f344554c53bde2ebb8cd2b7e3d1600ad64bf5122f344554c53bde2ebb");

        string memory thirtyThree = '{"a":"0x4bf5122f344554c53bde2ebb8cd2b7e3d1600ad64bf5122f344554c53bde2ebb00"}';
        assertEq(thirtyThree.readBytes(".a"), hex"4bf5122f344554c53bde2ebb8cd2b7e3d1600ad64bf5122f344554c53bde2ebb00");
    }

    function test_writeJson() public {
        string memory json = "json";
        json.serialize("a", uint256(123));
        string memory semiFinal = json.serialize("b", string("test"));
        string memory finalJson = json.serialize("c", semiFinal);
        finalJson.write(path);

        string memory json_ = vm.readFile(path);
        bytes memory data = json_.parseRaw("$");
        NestedJson memory decodedData = abi.decode(data, (NestedJson));

        assertEq(decodedData.a, 123);
        assertEq(decodedData.b, "test");
        assertEq(decodedData.c.a, 123);
        assertEq(decodedData.c.b, "test");
    }

    /*//////////////////////////////////////////////////////////////////////////
                                    keyExists
    //////////////////////////////////////////////////////////////////////////*/

    function test_KeyExists() public view {
        string memory json = '{"a":123,"b":{"c":true}}';
        assertTrue(json.keyExists("$"));
        assertTrue(json.keyExists(".a"));
        assertTrue(json.keyExists(".b"));
        assertTrue(json.keyExists(".b.c"));
        assertFalse(json.keyExists(".missing"));
        assertFalse(json.keyExists(".b.missing"));
    }

    /*//////////////////////////////////////////////////////////////////////////
                                      readers
    //////////////////////////////////////////////////////////////////////////*/

    function test_ReadUint() public pure {
        string memory json = '{"a":123,"b":{"c":456}}';
        assertEq(json.readUint(".a"), 123);
        assertEq(json.readUint(".b.c"), 456);
    }

    function test_ReadUintArray() public pure {
        string memory json = '{"a":[1,2,3]}';
        uint256[] memory expected = new uint256[](3);
        expected[0] = 1;
        expected[1] = 2;
        expected[2] = 3;
        assertEq(json.readUintArray(".a"), expected);
    }

    function test_ReadInt() public pure {
        string memory json = '{"a":-123,"b":{"c":456}}';
        assertEq(json.readInt(".a"), -123);
        assertEq(json.readInt(".b.c"), 456);
    }

    function test_ReadIntArray() public pure {
        string memory json = '{"a":[-1,0,2]}';
        int256[] memory expected = new int256[](3);
        expected[0] = -1;
        expected[1] = 0;
        expected[2] = 2;
        assertEq(json.readIntArray(".a"), expected);
    }

    function test_ReadBytes32() public pure {
        bytes32 expected = bytes32(uint256(1));
        string memory json = string.concat('{"a":"', vm.toString(expected), '"}');
        assertEq(json.readBytes32(".a"), expected);
    }

    function test_ReadBytes32Array() public pure {
        bytes32[] memory expected = new bytes32[](2);
        expected[0] = bytes32(uint256(1));
        expected[1] = bytes32(uint256(2));
        string memory json = string.concat('{"a":["', vm.toString(expected[0]), '","', vm.toString(expected[1]), '"]}');
        assertEq(json.readBytes32Array(".a"), expected);
    }

    function test_ReadString() public pure {
        string memory json = '{"a":"test","b":{"c":"nested"}}';
        assertEq(json.readString(".a"), "test");
        assertEq(json.readString(".b.c"), "nested");
    }

    function test_ReadStringArray() public pure {
        string memory json = '{"a":["foo","bar"]}';
        string[] memory expected = new string[](2);
        expected[0] = "foo";
        expected[1] = "bar";
        assertEq(json.readStringArray(".a"), expected);
    }

    function test_ReadAddress() public pure {
        string memory json = '{"a":"0x1111111111111111111111111111111111111111"}';
        assertEq(json.readAddress(".a"), address(0x1111111111111111111111111111111111111111));
    }

    function test_ReadAddressArray() public pure {
        string memory json =
            '{"a":["0x1111111111111111111111111111111111111111","0x2222222222222222222222222222222222222222"]}';
        address[] memory expected = new address[](2);
        expected[0] = address(0x1111111111111111111111111111111111111111);
        expected[1] = address(0x2222222222222222222222222222222222222222);
        assertEq(json.readAddressArray(".a"), expected);
    }

    function test_ReadBool() public pure {
        string memory json = '{"a":true,"b":false}';
        assertTrue(json.readBool(".a"));
        assertFalse(json.readBool(".b"));
    }

    function test_ReadBoolArray() public pure {
        string memory json = '{"a":[true,false,true]}';
        bool[] memory expected = new bool[](3);
        expected[0] = true;
        expected[1] = false;
        expected[2] = true;
        assertEq(json.readBoolArray(".a"), expected);
    }

    function test_ReadBytes() public pure {
        string memory json = '{"a":"0x1234"}';
        assertEq(json.readBytes(".a"), hex"1234");
    }

    function test_ReadBytesArray() public pure {
        string memory json = '{"a":["0x1234","0xdeadbeef"]}';
        bytes[] memory expected = new bytes[](2);
        expected[0] = hex"1234";
        expected[1] = hex"deadbeef";
        assertEq(json.readBytesArray(".a"), expected);
    }

    /*//////////////////////////////////////////////////////////////////////////
                        readers with a default value (`...Or`)
    //////////////////////////////////////////////////////////////////////////*/

    function test_ReadUintOr() public view {
        string memory json = '{"a":123}';
        assertEq(json.readUintOr(".a", 7), 123);
        assertEq(json.readUintOr(".missing", 7), 7);
    }

    function test_ReadUintArrayOr() public view {
        string memory json = '{"a":[1,2]}';
        uint256[] memory expected = new uint256[](2);
        expected[0] = 1;
        expected[1] = 2;
        uint256[] memory defaultValue = new uint256[](1);
        defaultValue[0] = 7;

        assertEq(json.readUintArrayOr(".a", defaultValue), expected);
        assertEq(json.readUintArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadIntOr() public view {
        string memory json = '{"a":-123}';
        assertEq(json.readIntOr(".a", -7), -123);
        assertEq(json.readIntOr(".missing", -7), -7);
    }

    function test_ReadIntArrayOr() public view {
        string memory json = '{"a":[-1,2]}';
        int256[] memory expected = new int256[](2);
        expected[0] = -1;
        expected[1] = 2;
        int256[] memory defaultValue = new int256[](1);
        defaultValue[0] = -7;

        assertEq(json.readIntArrayOr(".a", defaultValue), expected);
        assertEq(json.readIntArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadBytes32Or() public view {
        bytes32 expected = bytes32(uint256(1));
        bytes32 defaultValue = bytes32(uint256(7));
        string memory json = string.concat('{"a":"', vm.toString(expected), '"}');

        assertEq(json.readBytes32Or(".a", defaultValue), expected);
        assertEq(json.readBytes32Or(".missing", defaultValue), defaultValue);
    }

    function test_ReadBytes32ArrayOr() public view {
        bytes32[] memory expected = new bytes32[](2);
        expected[0] = bytes32(uint256(1));
        expected[1] = bytes32(uint256(2));
        bytes32[] memory defaultValue = new bytes32[](1);
        defaultValue[0] = bytes32(uint256(7));
        string memory json = string.concat('{"a":["', vm.toString(expected[0]), '","', vm.toString(expected[1]), '"]}');

        assertEq(json.readBytes32ArrayOr(".a", defaultValue), expected);
        assertEq(json.readBytes32ArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadStringOr() public view {
        string memory json = '{"a":"test"}';
        assertEq(json.readStringOr(".a", "default"), "test");
        assertEq(json.readStringOr(".missing", "default"), "default");
    }

    function test_ReadStringArrayOr() public view {
        string memory json = '{"a":["foo","bar"]}';
        string[] memory expected = new string[](2);
        expected[0] = "foo";
        expected[1] = "bar";
        string[] memory defaultValue = new string[](1);
        defaultValue[0] = "default";

        assertEq(json.readStringArrayOr(".a", defaultValue), expected);
        assertEq(json.readStringArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadAddressOr() public view {
        address expected = address(0x1111111111111111111111111111111111111111);
        address defaultValue = address(0x2222222222222222222222222222222222222222);
        string memory json = '{"a":"0x1111111111111111111111111111111111111111"}';

        assertEq(json.readAddressOr(".a", defaultValue), expected);
        assertEq(json.readAddressOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadAddressArrayOr() public view {
        string memory json =
            '{"a":["0x1111111111111111111111111111111111111111","0x2222222222222222222222222222222222222222"]}';
        address[] memory expected = new address[](2);
        expected[0] = address(0x1111111111111111111111111111111111111111);
        expected[1] = address(0x2222222222222222222222222222222222222222);
        address[] memory defaultValue = new address[](1);
        defaultValue[0] = address(0x3333333333333333333333333333333333333333);

        assertEq(json.readAddressArrayOr(".a", defaultValue), expected);
        assertEq(json.readAddressArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadBoolOr() public view {
        string memory json = '{"a":false}';
        assertFalse(json.readBoolOr(".a", true));
        assertTrue(json.readBoolOr(".missing", true));
    }

    function test_ReadBoolArrayOr() public view {
        string memory json = '{"a":[true,false]}';
        bool[] memory expected = new bool[](2);
        expected[0] = true;
        expected[1] = false;
        bool[] memory defaultValue = new bool[](1);
        defaultValue[0] = true;

        assertEq(json.readBoolArrayOr(".a", defaultValue), expected);
        assertEq(json.readBoolArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadBytesOr() public view {
        string memory json = '{"a":"0x1234"}';
        assertEq(json.readBytesOr(".a", hex"abcd"), hex"1234");
        assertEq(json.readBytesOr(".missing", hex"abcd"), hex"abcd");
    }

    function test_ReadBytesArrayOr() public view {
        string memory json = '{"a":["0x1234","0xdeadbeef"]}';
        bytes[] memory expected = new bytes[](2);
        expected[0] = hex"1234";
        expected[1] = hex"deadbeef";
        bytes[] memory defaultValue = new bytes[](1);
        defaultValue[0] = hex"abcd";

        assertEq(json.readBytesArrayOr(".a", defaultValue), expected);
        assertEq(json.readBytesArrayOr(".missing", defaultValue), defaultValue);
    }

    /*//////////////////////////////////////////////////////////////////////////
                                    serialize
    //////////////////////////////////////////////////////////////////////////*/

    // Each test serializes a value and reads it back with the matching reader. Every test uses its
    // own object key, because serialized objects are kept in memory under that key.

    function test_SerializeRootObject() public {
        string memory json = "serializeRootObject";
        string memory result = json.serialize('{"a":123,"b":"test"}');
        assertEq(result.readUint(".a"), 123);
        assertEq(result.readString(".b"), "test");
    }

    function test_SerializeBool() public {
        string memory json = "serializeBool";
        string memory result = json.serialize("a", true);
        assertTrue(result.readBool(".a"));
    }

    function test_SerializeBoolArray() public {
        string memory json = "serializeBoolArray";
        bool[] memory values = new bool[](2);
        values[0] = true;
        values[1] = false;
        string memory result = json.serialize("a", values);
        assertEq(result.readBoolArray(".a"), values);
    }

    function test_SerializeUintArray() public {
        string memory json = "serializeUintArray";
        uint256[] memory values = new uint256[](2);
        values[0] = 1;
        values[1] = type(uint256).max;
        string memory result = json.serialize("a", values);
        assertEq(result.readUintArray(".a"), values);
    }

    function test_SerializeInt() public {
        string memory json = "serializeInt";
        string memory result = json.serialize("a", int256(-123));
        assertEq(result.readInt(".a"), -123);
    }

    function test_SerializeIntArray() public {
        string memory json = "serializeIntArray";
        int256[] memory values = new int256[](2);
        values[0] = -1;
        values[1] = 2;
        string memory result = json.serialize("a", values);
        assertEq(result.readIntArray(".a"), values);
    }

    function test_SerializeAddress() public {
        string memory json = "serializeAddress";
        address value = address(0x1111111111111111111111111111111111111111);
        string memory result = json.serialize("a", value);
        assertEq(result.readAddress(".a"), value);
    }

    function test_SerializeAddressArray() public {
        string memory json = "serializeAddressArray";
        address[] memory values = new address[](2);
        values[0] = address(0x1111111111111111111111111111111111111111);
        values[1] = address(0x2222222222222222222222222222222222222222);
        string memory result = json.serialize("a", values);
        assertEq(result.readAddressArray(".a"), values);
    }

    function test_SerializeBytes32() public {
        string memory json = "serializeBytes32";
        bytes32 value = bytes32(uint256(1));
        string memory result = json.serialize("a", value);
        assertEq(result.readBytes32(".a"), value);
    }

    function test_SerializeBytes32Array() public {
        string memory json = "serializeBytes32Array";
        bytes32[] memory values = new bytes32[](2);
        values[0] = bytes32(uint256(1));
        values[1] = bytes32(uint256(2));
        string memory result = json.serialize("a", values);
        assertEq(result.readBytes32Array(".a"), values);
    }

    function test_SerializeBytes() public {
        string memory json = "serializeBytes";
        bytes memory value = hex"1234";
        string memory result = json.serialize("a", value);
        assertEq(result.readBytes(".a"), value);
    }

    function test_SerializeBytesArray() public {
        string memory json = "serializeBytesArray";
        bytes[] memory values = new bytes[](2);
        values[0] = hex"1234";
        values[1] = hex"deadbeef";
        string memory result = json.serialize("a", values);
        assertEq(result.readBytesArray(".a"), values);
    }

    function test_SerializeStringArray() public {
        string memory json = "serializeStringArray";
        string[] memory values = new string[](2);
        values[0] = "foo";
        values[1] = "bar";
        string memory result = json.serialize("a", values);
        assertEq(result.readStringArray(".a"), values);
    }

    function test_SerializeAccumulatesKeys() public {
        string memory json = "serializeAccumulatesKeys";
        json.serialize("a", uint256(1));
        string memory result = json.serialize("b", true);
        assertEq(result.readUint(".a"), 1);
        assertTrue(result.readBool(".b"));
    }

    /*//////////////////////////////////////////////////////////////////////////
                                      write
    //////////////////////////////////////////////////////////////////////////*/

    // With a `valueKey` the serialized object replaces only the value at that key of an existing
    // file, instead of overwriting the whole file.
    function test_WriteJsonValueKey() public {
        // `cache/` is git-ignored, so the tracked fixtures are left untouched.
        string memory file = string.concat(root, "/cache/std-json-write-value-key.json");
        vm.writeFile(file, '{"a":1,"b":2}');

        string memory json = "writeJsonValueKey";
        string memory serialized = json.serialize("x", uint256(10));
        serialized.write(file, "b");

        string memory written = vm.readFile(file);
        assertEq(written.readUint(".a"), 1);
        assertEq(written.readUint(".b.x"), 10);

        vm.removeFile(file);
    }
}
