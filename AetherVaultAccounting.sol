// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract AetherVaultAccounting {
    address public cfo;
    uint256 public DAILY_LIMIT;
    uint256 public totalApprovedToday;
    uint256 public lastResetTime;

    // Tukio (Event) litakalosomwa na mfumo wa uhasibu (Double-Entry)
    event MuamalaUmepitishwa(
        uint256 indexed nambaYaMuamala,
        address indexed mpokeaji,
        uint256 kiasi,
        uint256 kodeYaAkauntiDR, // Mfano: 5001 (Gharama/Expense)
        uint256 kodeYaAkauntiCR, // Mfano: 1001 (Hazina/Vault Cash)
        string maelezo,
        uint256 muda
    );

    event FedhaZimewekwa(address indexed mwekaji, uint256 kiasi, uint256 muda);

    uint256 public idadiYaMiamala;

    modifier niCfoPekee() {
        require(msg.sender == cfo, "Hitilafu: Ni CFO pekee anaruhusiwa");
        _;
    }

    constructor(uint256 _dailyLimit) payable {
        cfo = msg.sender;
        DAILY_LIMIT = _dailyLimit;
        lastResetTime = block.timestamp;
    }

    // Kuruhusu mkataba kupokea fedha
    receive() external payable {
        emit FedhaZimewekwa(msg.sender, msg.value, block.timestamp);
    }

    function pitishaMuamala(
        address payable _mpokeaji,
        uint256 _kiasi,
        uint256 _kodeYaAkauntiDR,
        string memory _maelezo
    ) external niCfoPekee {
        // Weka upya ukomo wa siku baada ya masaa 24
        if (block.timestamp >= lastResetTime + 1 days) {
            totalApprovedToday = 0;
            lastResetTime = block.timestamp;
        }

        require(_kiasi > 0, "Kiasi lazima kiwe zaidi ya 0");
        require(address(this).balance >= _kiasi, "Salio la hazina halitoshi");
        require(totalApprovedToday + _kiasi <= DAILY_LIMIT, "Umevuka ukomo wa matumizi ya leo");

        totalApprovedToday += _kiasi;
        idadiYaMiamala += 1;

        // Tuma fedha halisi kwenda kwa mpokeaji
        (bool imefanikiwa, ) = _mpokeaji.call{value: _kiasi}("");
        require(imefanikiwa, "Muamala umeshindwa kutuma fedha");

        // Rekodi tukio kwa ajili ya uhasibu (CR 1001 = Hazina imepungua)
        emit MuamalaUmepitishwa(
            idadiYaMiamala,
            _mpokeaji,
            _kiasi,
            _kodeYaAkauntiDR,
            1001, 
            _maelezo,
            block.timestamp
        );
    }

    function angaliaSalio() external view returns (uint256) {
        return address(this).balance;
    }
}
