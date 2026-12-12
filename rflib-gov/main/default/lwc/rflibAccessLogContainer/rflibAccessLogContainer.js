/*
 * Copyright (c) 2026 Johannes Fischer <fischer.jh@gmail.com>
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 *    this list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 * 3. Neither the name "RFLIB", the name of the copyright holder, nor the names of its
 *    contributors may be used to endorse or promote products derived from
 *    this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.
 */
import { LightningElement, api } from 'lwc';
import { createLogger } from 'c/rflibLogger';
import logView from '@salesforce/apex/rflib_AccessLogController.logView';

const logger = createLogger('rflibAccessLogContainer');

export default class RflibAccessLogContainer extends LightningElement {
    @api configName;
    @api objectApiName;

    _recordId;
    _connected = false;
    _loggedRecordIds = new Set();

    // A console tab can reuse the component for another record without running connectedCallback again,
    // so the view is logged from the setter as well.
    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        if (this._connected) {
            this.logViewOnce();
        }
    }

    connectedCallback() {
        this._connected = true;
        this.logViewOnce();
    }

    disconnectedCallback() {
        this._connected = false;
    }

    logViewOnce() {
        const recordId = this._recordId;
        if (!recordId || !this.configName || this._loggedRecordIds.has(recordId)) {
            return;
        }

        this._loggedRecordIds.add(recordId);
        logger.debug('Logging view of record {0} with access log config {1}', recordId, this.configName);

        logView({ configName: this.configName, recordId }).catch((error) => {
            logger.error('Failed to log view of record {0}: {1}', recordId, JSON.stringify(error));
        });
    }
}
